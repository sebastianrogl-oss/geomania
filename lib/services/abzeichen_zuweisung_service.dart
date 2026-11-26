import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/abzeichen_data.dart';
import 'abzeichen_service.dart';
import 'auth_service.dart';

/// Gezielte Abzeichen-Verleihung: einem einzelnen Spieler nachträglich eine
/// Münze geben, ohne App-Update.
///
/// ══ WOFÜR ══════════════════════════════════════════════════════════════════
///
/// Ehrungen, die sich nicht erspielen lassen und die niemand vorhersehen
/// kann: der erste Tester, jemand der einen Fehler gemeldet hat, der Gewinner
/// eines Wettbewerbs. Dafür ein Update zu bauen, hiesse: Store-Prüfung
/// abwarten und darauf hoffen, dass genau dieser Spieler aktualisiert.
///
/// ══ WIE EIN ABZEICHEN ZUGEWIESEN WIRD ══════════════════════════════════════
///
///     Sammlung:  abzeichen_zuweisungen
///     Dokument:  <uid des Spielers>
///
///     {
///       "abzeichen": ["urgestein", "..."],   // Liste von Abzeichen-IDs
///       "notiz": "Beta-Tester, Mail vom 3.11."   // optional, nur für mich
///     }
///
/// Die IDs sind die aus `lib/data/abzeichen_data.dart`. Unbekannte IDs werden
/// übersprungen und protokolliert — ein Tippfehler darf nicht dazu führen,
/// dass im Münzalbum ein Abzeichen auftaucht, das es nicht gibt.
///
/// GESCHRIEBEN WIRD NUR VON AUSSEN (Firebase-Konsole oder Admin-SDK). Die
/// Firestore-Regeln erlauben dem Spieler ausdrücklich nur zu LESEN, und nur
/// sein eigenes Dokument. Deshalb liegt die Sammlung auch nicht unter
/// `spieler/{uid}/` — dort hat der Besitzer Schreibrecht auf alles, und sich
/// selbst Abzeichen einzutragen wäre ein Formular.
///
/// ══ WARUM DAS DOKUMENT TROTZDEM BEI JEDEM START GELESEN WIRD ═══════════════
///
/// Was sich die App merkt, ist nicht "ich habe einmal nachgesehen", sondern
/// WELCHE Zuweisungen schon abgearbeitet sind — je Abzeichen einzeln. Wer
/// sich stattdessen nur "erledigt" merkte, bekäme eine zweite Zuweisung an
/// denselben Spieler nie mehr mit, und der Mechanismus wäre nach einmaligem
/// Gebrauch tot.
///
/// Ein Dokument-Lesen beim Start kostet wenig (der Update-Zwang liest ohnehin
/// eines), und verliehen oder angezeigt wird nur, was wirklich neu ist.
///
/// ══ VERTRÄGLICHKEIT ════════════════════════════════════════════════════════
///
/// MIT DER CLOUD-SICHERUNG: Verliehen wird über
/// [AbzeichenService.verleihen], also in denselben Schlüssel
/// `abzeichen_freigeschaltet`, der als Vereinigungs-Liste in die Cloud
/// wandert (siehe kVereinigungPraefixe in spielstand.dart). Das Abzeichen
/// erreicht alle Geräte des Spielers von selbst, ohne dass hier etwas
/// synchronisiert werden müsste.
///
/// MIT DEM URGESTEIN: Derselbe Ablauf, bewusst nach demselben Muster gebaut —
/// verleihen beim Start, Popup später auf dem Home-Screen, offener Zustand in
/// den Einstellungen (siehe [UrgesteinService]). Beide tragen ihren EIGENEN
/// Merker und laufen unabhängig. Treffen beide zusammen, zeigt der
/// Home-Screen erst das Urgestein und dann die Zuweisung — nacheinander, weil
/// [AbzeichenPopup.zeigen] awaitet.
///
/// Die Merker liegen in [nurGeraetPraefixe] und wandern nicht mit: Es sind
/// Notizen darüber, was DIESES Gerät noch zu zeigen hat. Dass ein zweites
/// Gerät sie dadurch erneut abarbeitet, ist folgenlos — [verleihen] ist
/// idempotent und meldet dort "war schon da", es gibt also auch kein zweites
/// Popup. Nur im engen Fenster, in dem die Cloud-Sicherung noch nicht
/// angekommen ist, kann die Ehrung auf einem neuen Gerät ein zweites Mal
/// gefeiert werden — das ist der harmlosere der beiden möglichen Fehler.
class AbzeichenZuweisungService {
  const AbzeichenZuweisungService._();

  static const sammlung = 'abzeichen_zuweisungen';
  static const feldAbzeichen = 'abzeichen';

  /// Schon abgearbeitete Zuweisungen, als `<uid>:<abzeichenId>`.
  ///
  /// MIT uid, nicht nur die ID: Auf einem geteilten Gerät oder nach einem
  /// Kontowechsel bezieht sich eine Zuweisung auf einen anderen Menschen, und
  /// ein Merker ohne uid würde sie verschlucken.
  static const _kErledigt = 'abzeichen_zuweisung_erledigt';

  /// Abzeichen, deren Popup noch gezeigt werden muss (IDs).
  ///
  /// In den Einstellungen und nicht in einer Variablen, aus demselben Grund
  /// wie beim Urgestein: Wer die App zwischen Verleihung und Ankunft auf dem
  /// Home-Screen schliesst, soll das Popup beim nächsten Mal bekommen, statt
  /// dass die Münze still im Album liegt.
  static const _kPopupOffen = 'abzeichen_zuweisung_popup_offen';

  /// So lange darf der Abruf höchstens dauern.
  static const zeitfenster = Duration(seconds: 5);

  /// Liest die Zuweisungen des angemeldeten Spielers und verleiht, was neu
  /// ist.
  ///
  /// Still und folgenlos, wenn niemand angemeldet ist, kein Dokument
  /// existiert, das Feld fehlt oder der Abruf scheitert — dann bleibt es beim
  /// nächsten Start einfach beim Versuch. Wirft nie: Eine Ehrung ist Beiwerk
  /// und darf den Start nicht aufhalten.
  static Future<void> pruefeBeimStart() async {
    try {
      // Die uid-Abfrage steht INNERHALB des try: AuthService.uid greift auf
      // FirebaseAuth.instance zu, und das wirft, wenn Firebase nicht
      // initialisiert ist. Im Spielbetrieb kann das nicht passieren (der
      // Aufruf hängt am Anmelde-Strom, der ohne Firebase nicht existiert) —
      // aber "wirft nie" ist eine Zusage dieser Methode, und eine Zusage, die
      // nur unter Annahmen gilt, ist keine.
      final uid = AuthService.uid;
      if (uid == null) return;

      final zugewiesen = await _zugewieseneIds(uid);
      await _verarbeiten(uid, zugewiesen);
    } catch (e) {
      debugPrint('[Abzeichen-Zuweisung] fehlgeschlagen: $e');
    }
  }

  /// DEBUG: Verarbeitet [ids], als stünden sie im Firestore-Dokument des
  /// Spielers — derselbe Weg wie [pruefeBeimStart] ab dem Lesen. Damit lässt
  /// sich Verleihen, Merken und Popup am Gerät prüfen, ohne die Konsole
  /// anzufassen. Ohne Anmeldung unter einer festen Ersatz-uid. Im Release
  /// wirkungslos.
  static Future<void> debugSimulieren(List<String> ids) async {
    if (!kDebugMode) return;
    String? uid;
    try {
      uid = AuthService.uid;
    } catch (_) {}
    await _verarbeiten(uid ?? 'debug', ids);
  }

  static Future<void> _verarbeiten(String uid, List<String> zugewiesen) async {
    if (zugewiesen.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final erledigt = (prefs.getStringList(_kErledigt) ?? []).toSet();
      final offen = (prefs.getStringList(_kPopupOffen) ?? []).toSet();

      var etwasNeu = false;
      for (final id in zugewiesen) {
        final merker = '$uid:$id';
        if (erledigt.contains(merker)) continue;
        if (abzeichenById(id) == null) {
          debugPrint('[Abzeichen-Zuweisung] unbekannte ID "$id" übersprungen');
          // Trotzdem als erledigt vermerken: Die ID wird auch beim nächsten
          // Start nicht plötzlich existieren, und sonst stünde die Warnung in
          // jedem Protokoll wieder.
          erledigt.add(merker);
          etwasNeu = true;
          continue;
        }
        final neu = await AbzeichenService.verleihen(id);
        erledigt.add(merker);
        etwasNeu = true;
        // Nur das Popup für WIRKLICH neue Münzen. Hatte der Spieler sie
        // schon (etwa über die Cloud von einem anderen Gerät), wäre eine
        // Feier dafür verwirrend.
        if (neu) offen.add(id);
      }

      if (!etwasNeu) return;
      await prefs.setStringList(_kErledigt, erledigt.toList());
      await prefs.setStringList(_kPopupOffen, offen.toList());
    } catch (e) {
      debugPrint('[Abzeichen-Zuweisung] fehlgeschlagen: $e');
    }
  }

  /// Die Abzeichen, deren Popup noch aussteht — in der Reihenfolge, in der
  /// sie im Münzalbum stehen, damit mehrere zusammen nicht willkürlich
  /// durcheinander erscheinen.
  static Future<List<Abzeichen>> offeneAbzeichen() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_kPopupOffen) ?? []).toSet();
    if (ids.isEmpty) return const [];
    return alleAbzeichen.where((a) => ids.contains(a.id)).toList();
  }

  /// Die Popups sind gezeigt.
  static Future<void> popupsErledigt() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPopupOffen);
  }

  /// Nur für Tests und den Debug-Bereich: alles vergessen, damit sich der
  /// Ablauf samt Popup mehrfach durchspielen lässt.
  static Future<void> debugZuruecksetzen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kErledigt);
    await prefs.remove(_kPopupOffen);
  }

  static Future<List<String>> _zugewieseneIds(String uid) async {
    final schnappschuss = await FirebaseFirestore.instance
        .collection(sammlung)
        .doc(uid)
        .get()
        .timeout(zeitfenster);
    final roh = schnappschuss.data()?[feldAbzeichen];
    // Was in Firestore steht, hat niemand typgeprüft eingetragen: alles, was
    // keine nicht-leere Zeichenkette ist, fällt heraus.
    if (roh is! List) return const [];
    return roh
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
}
