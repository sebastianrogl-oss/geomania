import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../data/abzeichen_data.dart';
import 'abzeichen_service.dart';
import 'auth_service.dart';
import 'debug_testhilfen.dart';
import 'profilbild_service.dart';

class RanglisteService {
  static final _db = FirebaseFirestore.instance;

  // Standard-Competition-Ranking ("1224"-Methode): gleiche Werte bekommen
  // denselben Rang, der nächste abweichende Wert überspringt entsprechend
  // viele Ränge (z.B. 1000/900/900/800 -> Rang 1/2/2/4, nicht 1/2/2/3 oder
  // 1/2/3/4). [absteigendSortiert] muss bereits nach Wert absteigend
  // sortiert sein (z.B. via Firestore orderBy) — dann lässt sich der Rang
  // rein aus der Position der ERSTEN gleichwertigen Zeile ableiten, ohne für
  // jede Zeile die gesamte Liste erneut zu durchsuchen.
  static List<int> _berechneRaenge(List<num> absteigendSortiert) {
    final raenge = <int>[];
    for (var i = 0; i < absteigendSortiert.length; i++) {
      if (i > 0 && absteigendSortiert[i] == absteigendSortiert[i - 1]) {
        raenge.add(raenge[i - 1]);
      } else {
        raenge.add(i + 1);
      }
    }
    return raenge;
  }

  static String get _heutigerTag => tagString(DateTime.now());

  /// Firestore-Collection-Key im Format 'JJJJMMTT' für ein beliebiges Datum
  /// (nicht nur heute) — genutzt für die 14-Tage-Historie und die Bereinigung
  /// alter Tage. Absichtlich lexikografisch sortierbar (fest zweistellig
  /// gepaddet), auch wenn das hier nicht ausgenutzt wird.
  static String tagString(DateTime d) => '${d.year}'
      '${d.month.toString().padLeft(2, '0')}'
      '${d.day.toString().padLeft(2, '0')}';

  /// Die ID des höchsten aktuell freigeschalteten Abzeichens dieses Spielers,
  /// oder null — wird beim Hochladen eines Tagesergebnisses mitgeschrieben
  /// (Teil 5), damit die Rangliste ein Icon dazu zeigen kann.
  static Future<String?> _topAbzeichen() async {
    final freigeschaltete = await AbzeichenService.getFreigeschaltete();
    return topAbzeichenId(freigeschaltete);
  }

  // Tages-Ergebnis einer Challenge speichern.
  // Überschreibt NUR wenn besser als der bereits gespeicherte Wert
  // (ein Versuch pro Tag, aber kein Downgrade bei Mehrfach-Trigger).
  static Future<void> ergebnisSpeichern({
    required String challengeId,
    required num wert,
  }) async {
    final uid = AuthService.uid;
    final name = AuthService.anzeigename;
    if (uid == null) return;

    final ref = _db
        .collection('ranglisten')
        .doc(challengeId)
        .collection(_heutigerTag)
        .doc(uid);

    try {
      final snap = await ref.get();
      final alt = snap.exists ? (snap.data()?['punkte'] as num? ?? 0) : null;
      if (alt == null || wert > alt) {
        await ref.set({
          'uid': uid,
          'anzeigename': name ?? 'Spieler',
          'punkte': wert,
          'profilbild': await ProfilbildService.getProfilbild(),
          'topAbzeichen': await _topAbzeichen(),
          'erstelltAm': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Rangliste speichern Fehler: $e');
    }
  }

  // ── 14-Tage-Rollfenster ──────────────────────────────────────────────────
  //
  // Speichert wie ergebnisSpeichern() und räumt zusätzlich den Tag GENAU
  // 15 Tage vor heute ab (1 Tag Sicherheitsabstand zum sichtbaren 14-Tage-
  // Fenster, siehe Abschluss-Check-Kommentar im Rangliste-Screen). Läuft bei
  // JEDEM Spieler mit, der ein Ergebnis speichert — reicht ohne eigene Cloud
  // Function, weil Firestore-Client-SDKs keine Subcollections auflisten
  // können, hier aber der exakte Tages-Key direkt berechnet statt gelistet
  // wird. Das Löschen fremder Einträge erlaubt firestore.rules NUR wenn deren
  // erstelltAm bereits > 14 Tage alt ist (siehe dortiger Kommentar).
  static Future<void> ergebnisSpeichernMitBereinigung({
    required String challengeId,
    required num wert,
  }) async {
    // Debug mit erzwungener Kategorie: nicht in die Rangliste, die alle
    // Spieler eines Tages in derselben Kategorie vergleicht. Im Release
    // immer false.
    if (DebugTestHilfen.ranglisteGesperrt) {
      debugPrint('🐞 Rangliste übersprungen — Kategorie erzwungen');
      return;
    }
    await ergebnisSpeichern(
      challengeId: challengeId,
      wert: wert,
    );

    final vorFuenfzehnTagen = DateTime.now().subtract(const Duration(days: 15));
    final altTag = tagString(vorFuenfzehnTagen);

    try {
      final altCollection = _db
          .collection('ranglisten')
          .doc(challengeId)
          .collection(altTag);

      // Batch-weise löschen (nicht alle auf einmal) — Kosten-/Rate-Limit-
      // Schutz, reicht über mehrere Aufrufe verteilt trotzdem zeitnah aus.
      final altDocs = await altCollection.limit(50).get();
      for (final doc in altDocs.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      // Einzelne Dokumente können hier per Regel abgelehnt werden (z.B. noch
      // keine 14 Tage alt durch Zeitzonen-Grenzfälle) — das darf das
      // eigentliche Speichern oben nicht beeinträchtigen, daher nur loggen.
      debugPrint('Rangliste-Bereinigung Fehler: $e');
    }
  }

  // Top 100 der Tages-Rangliste für [tag] (Standard: heute) — [tag] erlaubt
  // das Zurückblättern durch die 14-Tage-Historie im Rangliste-Screen.
  /// Gibt null zurueck, wenn die Rangliste NICHT GELADEN werden konnte —
  /// leere Liste heisst dagegen: geladen, aber noch niemand hat gespielt.
  static Future<List<RanglistenEintrag>?> ladeTagesRangliste(
      String challengeId, {
    DateTime? tag,
  }) async {
    try {
      final q = await _db
          .collection('ranglisten')
          .doc(challengeId)
          .collection(tag == null ? _heutigerTag : tagString(tag))
          .orderBy('punkte', descending: true)
          .limit(100)
          .get();
      final raenge = _berechneRaenge(
          q.docs.map((d) => d.data()['punkte'] as num? ?? 0).toList());
      return q.docs.asMap().entries.map((e) {
        // Über .data() (eine reguläre Map) statt über den []-Operator auf
        // dem QueryDocumentSnapshot selbst zugreifen: Firestore wirft bei
        // Snapshot[] einen StateError für fehlende Felder, eine Map gibt bei
        // einem fehlenden Key dagegen einfach null zurück — wichtig, da
        // ältere Einträge (vor Einführung von 'profilbild') dieses Feld noch
        // nicht haben.
        final d = e.value.data();
        return RanglistenEintrag(
          rang: raenge[e.key],
          uid: d['uid'] ?? '',
          name: d['anzeigename'] ?? 'Spieler',
          wert: d['punkte'] ?? 0,
          istIch: _istIch(d['uid']),
          topAbzeichen: d['topAbzeichen'] as String?,
          profilbildPfad: d['profilbild'] as String?,
        );
      }).toList();
    } catch (e) {
      debugPrint('Rangliste laden Fehler: $e');
      return [];
    }
  }

  // Eigener Platz + Teilnehmerzahl in der heutigen Tages-Rangliste einer
  // Challenge — für die "Platz X von Y Spielern heute"-Zeile im Ergebnis-
  // Screen. Nutzt Aggregations-Abfragen (.count()), damit NICHT alle
  // Dokumente geladen werden müssen (funktioniert auch jenseits von Top 100).
  // Gibt null zurück bei fehlendem Login, Fehler oder wenn heute noch niemand
  // gespielt hat.
  static Future<({int platz, int gesamt})?> ladeEigenenPlatzHeute(
      String challengeId, num eigenerWert) async {
    final uid = AuthService.uid;
    if (uid == null) return null;
    try {
      final coll = _db
          .collection('ranglisten')
          .doc(challengeId)
          .collection(_heutigerTag);

      final gesamtSnap = await coll.count().get();
      final gesamt = gesamtSnap.count ?? 0;
      if (gesamt == 0) return null;

      // Für den Vergleich den TATSÄCHLICH gespeicherten eigenen Wert nutzen,
      // nicht den frisch übergebenen Session-Wert: ergebnisSpeichern()
      // überschreibt nur bei einer Verbesserung, daher bleibt bei einem
      // schlechteren Wiederholungsversuch der alte (höhere) Firestore-Wert
      // stehen. Ohne diesen Abgleich würde das eigene, bessere gespeicherte
      // Ergebnis in der "besser als mich"-Zählung sich selbst mitzählen
      // (z.B. "#2 von 1" als einziger Spieler).
      final eigenesDoc = await coll.doc(uid).get();
      final gespeicherterWert =
          (eigenesDoc.data()?['punkte'] as num?) ?? eigenerWert;

      final besserSnap = await coll
          .where('punkte', isGreaterThan: gespeicherterWert)
          .count()
          .get();
      final platz = (besserSnap.count ?? 0) + 1;

      return (platz: platz, gesamt: gesamt);
    } catch (e) {
      debugPrint('Platz laden Fehler: $e');
      return null;
    }
  }

  // Aktualisiert das Profilbild sofort im Spieler-Dokument. Bereits
  // hochgeladene Ranglisten-Einträge werden erst beim nächsten Ergebnis-
  // Upload nachgezogen (ergebnisSpeichern liest das Profilbild bei jedem
  // Aufruf frisch aus SharedPreferences).
  static Future<void> profilbildAktualisieren(String pfad) async {
    final uid = AuthService.uid;
    if (uid == null) return;
    try {
      await _db.collection('spieler').doc(uid).set({
        'profilbild': pfad,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Profilbild aktualisieren Fehler: $e');
    }
  }

  /// Gehört dieser Ranglisten-Eintrag dem angemeldeten Spieler?
  ///
  /// Verglichen wird die uid, nicht der Anzeigename — Namen sind zwar
  /// reserviert (siehe anzeigenamen_reserviert), aber sie ändern sich, und
  /// ein alter Eintrag trägt dann noch den alten.
  ///
  /// DIE null-PRÜFUNG IST NICHT ÜBERFLÜSSIG: Ohne sie ergäbe `null == null`
  /// true. Wer nicht angemeldet ist ([AuthService.uid] ist null), hätte dann
  /// jeden Alt-Eintrag ohne uid-Feld als "seinen" markiert bekommen — grün
  /// hinterlegt, mit dem eigenen Profilbild daneben.
  static bool _istIch(Object? uidImEintrag) {
    final ich = AuthService.uid;
    return ich != null && uidImEintrag == ich;
  }

  // ── Kontolöschung ────────────────────────────────────────────────────────

  /// Die vier Challenges, unter denen Ranglisten-Einträge abgelegt werden —
  /// die Dokument-IDs unter `ranglisten/`, nicht die lokalen Rekord-Schlüssel
  /// aus dem Profil-Screen (die heissen anders: 'preis', 'higher_lower', …).
  ///
  /// Die Liste stand bisher nur als privates enum im Rangliste-Screen. Sie
  /// gehört hierher: Wer Einträge schreibt, muss sie auch wieder löschen
  /// können, und beides ohne Oberfläche.
  static const alleChallengeIds = ['schaetzen', 'higherlower', 'ranking', 'sizeitup'];

  /// ALTLASTEN der früheren Portfolio-Challenge, die bei einer Kontolöschung
  /// trotzdem noch mitgehen: die Tagesranglisten unter `ranglisten/portfolio`
  /// und der Eintrag in `portfolio_alltime`. Beide tragen den Anzeigenamen
  /// und sind für alle angemeldeten Spieler lesbar.
  ///
  /// Kann raus, sobald beides in der Firebase-Konsole gelöscht ist UND die
  /// Lösch-Regel für portfolio_alltime aus firestore.rules entfernt wurde —
  /// vorher nicht: Ohne die Regel schlüge der ganze Batch fehl.
  static const _altlastenIds = ['portfolio'];

  /// Wie weit die Löschung zurückgreift. Das sichtbare Fenster ist 14 Tage,
  /// bereinigt wird ab Tag 15 — hier bewusst das Doppelte, damit auch Tage
  /// mitgehen, die das Rollfenster übersprungen hat (es räumt pro Aufruf
  /// GENAU den Tag 15 ab; wird eine Challenge einen Tag lang von niemandem
  /// gespielt, bleibt dieser Tag ungeräumt liegen).
  static const _kLoeschFensterTage = 30;

  /// Löscht alle Ranglisten-Einträge von [uid], dazu die Altlasten der
  /// Portfolio-Challenge ([_altlastenIds]).
  ///
  /// ══ WARUM TAGE GERECHNET STATT GELISTET WERDEN ═════════════════════════
  ///
  /// Die Einträge liegen unter `ranglisten/{challengeId}/{tag}/{uid}`. Der
  /// Tag ist eine SUBCOLLECTION, und Firestore-Client-SDKs können
  /// Subcollections nicht auflisten — es gibt also keinen Weg, "alle Tage
  /// dieses Spielers" abzufragen. Derselbe Trick wie beim Rollfenster: Die
  /// Tages-Keys sind aus dem Datum berechenbar ('JJJJMMTT'), also werden sie
  /// berechnet statt gelistet, und ein Löschen ins Leere ist kostenlos
  /// erlaubt (Firestore meldet keinen Fehler für ein Dokument, das es nicht
  /// gibt).
  ///
  /// Ein einziger Batch statt 120 Einzelaufrufen: eine Runde zum Server,
  /// und entweder geht alles durch oder nichts — ein halb gelöschter
  /// Spieler, der in einer Rangliste weiterlebt, wäre der schlechtere
  /// Zwischenstand.
  ///
  /// Wirft bei Misserfolg: Der Aufrufer (die Löschkette in [AuthService])
  /// entscheidet, ob das den Abbruch wert ist — hier ist es das nicht.
  static Future<void> loescheEintraegeVon(String uid) async {
    final batch = _db.batch();
    final heute = DateTime.now();

    for (final challengeId in [...alleChallengeIds, ..._altlastenIds]) {
      for (var zurueck = 0; zurueck <= _kLoeschFensterTage; zurueck++) {
        final tag = tagString(heute.subtract(Duration(days: zurueck)));
        batch.delete(
            _db.collection('ranglisten').doc(challengeId).collection(tag).doc(uid));
      }
    }
    batch.delete(_db.collection('portfolio_alltime').doc(uid));

    await batch.commit();
  }
}

class RanglistenEintrag {
  final int rang;
  final String uid;
  final String name;
  final num wert;
  final bool istIch;
  final String? topAbzeichen;
  final String? profilbildPfad;
  RanglistenEintrag({
    required this.rang,
    required this.uid,
    required this.name,
    required this.wert,
    required this.istIch,
    this.topAbzeichen,
    this.profilbildPfad,
  });
}
