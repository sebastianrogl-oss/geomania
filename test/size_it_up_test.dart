import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/services/geo_umrisse.dart';
import 'package:geomania/services/size_it_up.dart';
import 'package:geomania/widgets/size_it_up_buehne.dart';

// ── Size It Up, Phase 1 ──────────────────────────────────────────────────────
//
// Das Spiel steht und fällt mit zwei Zusagen, und beide sind am Gerät nur
// mühsam zu beurteilen:
//
//   1. WAS MAN SIEHT, IST WAS BEWERTET WIRD. Fährt die Auflösung eine Größe
//      an, die nicht dem Verhältnis entspricht, nach dem die Punkte vergeben
//      werden, lügt das Spiel — und zwar unauffällig. Der Test "was man sieht"
//      misst deshalb die GEZEICHNETE Fläche beider Umrisse und vergleicht ihr
//      Verhältnis mit dem eingestellten.
//   2. NICHTS LÄUFT ÜBER DEN RAND, NICHTS WIRD UNSICHTBAR KLEIN. Beide
//      Länder teilen sich die Bühne und werden gemeinsam eingepasst; an den
//      Enden wird die Anzeige gedämpft, friert aber nie ein. Geht das schief, ist die Runde
//      unspielbar.
//
// Gerechnet wird gegen die ECHTEN Umrisse aus assets/geo — ein Test mit
// Rechtecken würde genau die Fälle verfehlen, auf die es ankommt (Chile ist
// lang und dünn, Nepal breit und flach, Indonesien ein Archipel).


/// Ein Länderpaar, das die Bühne durchrechnen soll.
typedef Paar = (String a, String b);

double _flaeche(String iso) =>
    countryRankings.firstWhere((c) => c.iso2 == iso).area ?? 0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Die Verhältnis-Skala', () {
    final sk = verhaeltnisSkala();

    test('ist logarithmisch und hat die 1 in der Mitte', () {
      expect(sk.logarithmisch, isTrue);
      // Der eigentliche Grund für die Log-Achse: ×1 muss mittig liegen, sonst
      // ist die halbe Spielwelt (alles kleiner als A) auf einen Rand gequetscht.
      expect(sk.positionVon(1), closeTo(0.5, 0.001));
      expect(sk.positionVon(kVerhaeltnisMin), closeTo(0, 0.001));
      expect(sk.positionVon(kVerhaeltnisMax), closeTo(1, 0.001));
    });

    test('jede Verdopplung ist derselbe Weg', () {
      final a = sk.positionVon(2) - sk.positionVon(1);
      final b = sk.positionVon(4) - sk.positionVon(2);
      final c = sk.positionVon(1 / 2) - sk.positionVon(1 / 4);
      expect(a, closeTo(b, 0.001));
      expect(a, closeTo(c, 0.001));
    });

    test('Position und Wert sind Umkehrungen voneinander', () {
      for (final v in [kVerhaeltnisMin, 0.3, 0.5, 1.0, 2.0, 4.0,
        kVerhaeltnisMax]) {
        expect(sk.wertAn(sk.positionVon(v)), closeTo(v, 1e-9), reason: '$v');
      }
    });

    test('die Marken liegen alle auf dem Regler', () {
      for (final v in [...reglerMarkenLang(), ...reglerMarkenKurz()]) {
        final p = sk.positionVon(v);
        expect(p, inInclusiveRange(0.0, 1.0), reason: '$v');
      }
    });
  });

  group('Die Anzeige des Faktors', () {
    test('zeigt gerundete, lesbare Werte', () {
      expect(formatiereVerhaeltnis(1), '×1');
      expect(formatiereVerhaeltnis(2), '×2');
      expect(formatiereVerhaeltnis(0.5), '×0,5');
      expect(formatiereVerhaeltnis(2.5), '×2,5');
      expect(formatiereVerhaeltnis(0.125), '×0,13');
    });

    test('keine falsch genauen Nachkommanullen', () {
      expect(formatiereVerhaeltnis(2.0), isNot(contains(',0')));
      expect(formatiereVerhaeltnis(1.0), '×1');
    });
  });

  group('Die Bewertung', () {
    test('ein Treffer gibt die volle Punktzahl', () {
      expect(punkteFuer(2.0, 2.0), kMaxPunkteProRunde);
      expect(punkteFuer(0.25, 0.25), kMaxPunkteProRunde);
    });

    test('derselbe Faktor-Fehler kostet überall gleich viel', () {
      // Der Kern der logarithmischen Achse: Faktor 2 daneben ist bei ×0,25
      // dasselbe wie bei ×4. Auf einer linearen Achse wäre das grob unfair.
      expect(punkteFuer(0.5, 0.25), punkteFuer(4.0, 2.0));
      expect(punkteFuer(0.25, 0.5), punkteFuer(2.0, 4.0));
    });

    test('die Kurve fällt so, wie sie dokumentiert ist', () {
      // Die Tabelle im Kommentar von punkteFuer — wer die Kurve ändert, ändert
      // hier mit und sieht, was er anrichtet.
      // Hängt an kBewertungsSpanne, NICHT an der Reglerspanne: Der Regler
      // wurde von 5 auf 8 geweitet, und diese Zahlen blieben dieselben.
      const erwartet = [
        (1.05, 91), (1.1, 84), (1.25, 67), (1.5, 48),
        (2.0, 28), (2.5, 19), (3.0, 13), (4.0, 8), (5.0, 5),
      ];
      for (final (faktor, punkte) in erwartet) {
        expect(punkteFuer(faktor, 1.0), punkte, reason: '×$faktor');
      }
    });

    test('ganz daneben gibt wenig, aber nie weniger als null', () {
      expect(punkteFuer(kVerhaeltnisMin, kVerhaeltnisMax),
          inInclusiveRange(0, 2));
      expect(punkteFuer(kVerhaeltnisMax, kVerhaeltnisMin),
          inInclusiveRange(0, 2));
    });

    test('bewertet wird der Reglerwert, nicht die gedämpfte Anzeige', () {
      // Jenseits der Schwelle zeigt die Bühne ×7 kleiner, als es ist —
      // bewertet wird trotzdem ×7.
      expect(anzeigeVerhaeltnis(7), lessThan(7));
      expect(punkteFuer(7, 3), lessThan(punkteFuer(5, 3)));
      expect(punkteFuer(7, 7), kMaxPunkteProRunde);
      expect(punkteFuer(1 / 7, 1 / 7), kMaxPunkteProRunde);
    });
  });

  group('Die Dämpfung der Anzeige', () {
    test('bis zur Schwelle exakt, an beiden Enden', () {
      for (final v in [1 / kAnzeigeExaktBis, 0.3, 0.5, 1.0, 2.0, 3.0,
        3.5, kAnzeigeExaktBis]) {
        expect(anzeigeVerhaeltnis(v), closeTo(v, 1e-9), reason: '×$v');
      }
    });

    test('der Anschlag zeigt genau den vorgesehenen Wert', () {
      expect(anzeigeVerhaeltnis(kVerhaeltnisMax),
          closeTo(kAnzeigeAmAnschlag, 1e-6));
      expect(anzeigeVerhaeltnis(kVerhaeltnisMin),
          closeTo(1 / kAnzeigeAmAnschlag, 1e-6));
    });

    test('jede Reglerbewegung bis zum Anschlag verändert das Bild', () {
      // DAS PROBLEM DES HARTEN DECKELS: Zwischen ×5 und ×8 tat sich nichts.
      // Über alle 500 Reglerstufen muss die Anzeige streng wachsen — und
      // zwar spürbar, nicht nur um Rundungsrauschen.
      final sk = verhaeltnisSkala();
      var vorher = anzeigeVerhaeltnis(sk.wertAn(0));
      for (var i = 1; i <= kReglerStufen; i++) {
        final jetzt = anzeigeVerhaeltnis(sk.wertAn(i / kReglerStufen));
        // Je Stufe mindestens 0,15 % mehr Fläche (exakt wären es 0,83 %).
        expect(jetzt / vorher, greaterThan(1.0015), reason: 'Stufe $i');
        vorher = jetzt;
      }
    });

    test('×8 ist sichtbar größer als ×5', () {
      final f5 = anzeigeVerhaeltnis(5);
      final f8 = anzeigeVerhaeltnis(8);
      expect(f8 / f5, greaterThan(1.25));
      expect(anzeigeVerhaeltnis(1 / 5) / anzeigeVerhaeltnis(1 / 8),
          closeTo(f8 / f5, 1e-9));
    });

    test('kein Knick an der Schwelle', () {
      // Die Steigung auf der Log-Achse ist links und rechts der Schwelle 1.
      double steigung(double v, double h) =>
          (log(anzeigeVerhaeltnis(v * exp(h))) - log(anzeigeVerhaeltnis(v))) /
          h;
      expect(steigung(kAnzeigeExaktBis, 1e-6), closeTo(1, 1e-3));
      expect(steigung(kAnzeigeExaktBis, -1e-6), closeTo(1, 1e-3));
    });

    test('die Tabelle im Kommentar stimmt', () {
      const erwartet = [(5.0, 4.86), (6.0, 5.52), (7.0, 6.05), (8.0, 6.5)];
      for (final (regler, buehne) in erwartet) {
        expect(anzeigeVerhaeltnis(regler), closeTo(buehne, 0.05),
            reason: '×$regler');
      }
    });
  });

  group('Die Flächenrechnung', () {
    test('ein Einheitsquadrat hat die Fläche 1', () {
      const quadrat = [
        Offset(0, 0),
        Offset(1, 0),
        Offset(1, 1),
        Offset(0, 1),
      ];
      expect(ringFlaeche(quadrat), closeTo(1, 1e-9));
    });

    test('die Umlaufrichtung ist gleichgültig', () {
      const rechts = [Offset(0, 0), Offset(2, 0), Offset(2, 1), Offset(0, 1)];
      final links = rechts.reversed.toList();
      expect(ringFlaeche(rechts), closeTo(ringFlaeche(links), 1e-9));
    });

    test('mehrere Ringe zählen zusammen', () {
      const a = [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)];
      const b = [Offset(5, 5), Offset(7, 5), Offset(7, 6), Offset(5, 6)];
      expect(ringeFlaeche([a, b]), closeTo(3, 1e-9));
    });
  });

  group('Die Bühne rechnet die Fläche, nicht die Bounding-Box', () {
    // Zwei Länder mit gleicher Fläche, aber völlig verschiedener Form: ein
    // langes dünnes und ein kompaktes. Über die Bounding-Box normiert wären
    // sie gleich hoch — über die Fläche sind sie gleich GROSS, und genau
    // darum geht es.
    final lang = [
      [const Offset(0, 0), const Offset(1, 0), const Offset(1, 10),
        const Offset(0, 10)]
    ];
    final kompakt = [
      [const Offset(0, 0), const Offset(3.1623, 0),
        const Offset(3.1623, 3.1623), const Offset(0, 3.1623)]
    ];

    SizeItUpMasse masse(double verhaeltnis) => buehneMasse(
          flaeche: const Size(300, 300),
          bboxA: const Rect.fromLTWH(0, 0, 1, 10),
          bboxB: const Rect.fromLTWH(0, 0, 3.1623, 3.1623),
          flaecheProjA: ringeFlaeche(lang),
          flaecheProjB: ringeFlaeche(kompakt),
          verhaeltnis: verhaeltnis,
        );

    double gezeichnetesVerhaeltnis(SizeItUpMasse m) =>
        ringeFlaeche(kompakt) * m.skalaB * m.skalaB /
        (ringeFlaeche(lang) * m.skalaA * m.skalaA);

    test('gleiche Fläche wird gleich groß gezeichnet', () {
      expect(gezeichnetesVerhaeltnis(masse(1.0)), closeTo(1.0, 0.001));
    });

    test('das gezeichnete Flächenverhältnis IST der Reglerwert', () {
      // Auch wenn A dabei mitschrumpft: Was zählt, ist B:A.
      for (final v in [0.25, 0.5, 1.0, 2.0, 3.0, kAnzeigeExaktBis]) {
        expect(gezeichnetesVerhaeltnis(masse(v)), closeTo(v, v * 0.001),
            reason: '×$v');
        expect(masse(v).gedaempft, isFalse, reason: '×$v');
      }
    });

    test('jenseits der Schwelle gedämpft, aber nie eingefroren', () {
      for (final v in [5.0, 6.0, 7.0, kVerhaeltnisMax]) {
        expect(gezeichnetesVerhaeltnis(masse(v)),
            closeTo(anzeigeVerhaeltnis(v), 0.01), reason: '×$v');
        expect(masse(v).gedaempft, isTrue, reason: '×$v');
      }
      expect(masse(kVerhaeltnisMax).skalaB, isNot(masse(5).skalaB));
      expect(masse(kVerhaeltnisMin).skalaB, isNot(masse(1 / 5).skalaB));
    });

    test('unbrauchbare Eingaben liefern eine leere Bühne statt zu werfen', () {
      for (final m in [
        buehneMasse(
            flaeche: Size.zero,
            bboxA: const Rect.fromLTWH(0, 0, 1, 1),
            bboxB: const Rect.fromLTWH(0, 0, 1, 1),
            flaecheProjA: 1,
            flaecheProjB: 1,
            verhaeltnis: 1),
        buehneMasse(
            flaeche: const Size(300, 300),
            bboxA: const Rect.fromLTWH(0, 0, 1, 1),
            bboxB: const Rect.fromLTWH(0, 0, 1, 1),
            flaecheProjA: 0,
            flaecheProjB: 1,
            verhaeltnis: 1),
      ]) {
        expect(m.skalaA, 0);
      }
    });
  });

  group('Gegen die echten Umrisse', () {
    late Map<String, List<List<Offset>>> ringe;

    // JEDES ÜBUNGSPAAR wird durchgerechnet — die Liste steht nicht noch
    // einmal hier, sondern kommt aus dem Code. Ein neues Paar ist damit
    // automatisch mitgeprüft, statt dass jemand daran denken muss.
    //
    // Dazu Paare, die der Übungsmodus NICHT enthält, aber die Rechnung an den
    // Rand bringen: der Riese gegen den Riesen, der Zwerg gegen den Nachbarn,
    // der Archipel, das lange dünne Land in beide Richtungen.
    const zusatz = <Paar>[
      ('RU', 'CN'), ('LU', 'BE'), ('ID', 'MN'),
      ('NP', 'CL'), ('AU', 'IN'), ('FR', 'DE'),
    ];
    final paare = <Paar>[...kUebungsPaare, ...zusatz];

    /// Reglerstellungen über den ganzen Mess-Bereich, die Enden eingeschlossen.
    final stellungen = [
      for (var i = 0; i <= 24; i++)
        verhaeltnisSkala().wertAn(i / 24),
    ];

    setUpAll(() async {
      ringe = await ladeGeoRinge();
      await ladeFeineUmrisse(
          ringe, paare.expand((p) => [p.$1, p.$2]).toSet());
    });

    test('alle Testpaare haben Umrisse und Flächenangaben', () {
      for (final p in paare) {
        for (final iso in [p.$1, p.$2]) {
          expect(ringe[iso], isNotNull, reason: iso);
          expect(ringe[iso]!, isNotEmpty, reason: iso);
          expect(_flaeche(iso), greaterThan(0), reason: iso);
        }
      }
    });

    test('nichts läuft über den Rand — bei keiner Stellung, auch mit Tipp',
        () {
      // Die Zusage, die die Runde spielbar hält. 288 ist die Bühnenbreite
      // auf einem 320er-Schirm, 380 die auf einem 412er.
      for (final schirm in [const Size(288, 170), const Size(380, 240)]) {
        for (final p in paare) {
          final projA = laeaProjektion(ringe[p.$1]!);
          final projB = laeaProjektion(ringe[p.$2]!);
          final bbA = ringeBbox(projA)!;
          final bbB = ringeBbox(projB)!;
          for (final v in stellungen) {
            // Ohne Tipp, und mit einem Tipp an beiden Enden — der zu groß
            // geschätzte ist der heikle Fall.
            for (final tipp in [null, kVerhaeltnisMin, kVerhaeltnisMax]) {
              final m = buehneMasse(
                flaeche: schirm,
                bboxA: bbA,
                bboxB: bbB,
                flaecheProjA: ringeFlaeche(projA),
                flaecheProjB: ringeFlaeche(projB),
                verhaeltnis: v,
                tipp: tipp,
              );
              final bSpalte = bbB.width * max(m.skalaB, m.skalaTipp ?? 0);
              final breite = bbA.width * m.skalaA +
                  schirm.width * kBuehneLuecke +
                  bSpalte;
              final grund = '${p.$1}/${p.$2} ×${v.toStringAsFixed(2)} '
                  'Tipp $tipp auf $schirm';
              expect(breite, lessThanOrEqualTo(schirm.width + 0.5),
                  reason: '$grund zu breit');
              expect(bbB.height * m.skalaB,
                  lessThanOrEqualTo(schirm.height + 0.5),
                  reason: '$grund: B zu hoch');
              expect(bbB.height * (m.skalaTipp ?? 0),
                  lessThanOrEqualTo(schirm.height + 0.5),
                  reason: '$grund: Tipp zu hoch');
              expect(bbA.height * m.skalaA,
                  lessThanOrEqualTo(schirm.height + 0.5),
                  reason: '$grund: A zu hoch');
            }
          }
        }
      }
    });

    test('auch das kleinere Land bleibt am Anschlag sichtbar (320 px)', () {
      // An beiden Enden des Anzeige-Bereichs ist eines der beiden Länder
      // klein. Es darf nicht zum Punkt werden — und anheben darf die Bühne
      // es nicht mehr, das verfälschte das Verhältnis.
      const schirm = Size(288, 170);
      for (final p in paare) {
        final projA = laeaProjektion(ringe[p.$1]!);
        final projB = laeaProjektion(ringe[p.$2]!);
        final bbA = ringeBbox(projA)!;
        final bbB = ringeBbox(projB)!;
        for (final v in [kVerhaeltnisMin, kVerhaeltnisMax]) {
          final m = buehneMasse(
            flaeche: schirm,
            bboxA: bbA,
            bboxB: bbB,
            flaecheProjA: ringeFlaeche(projA),
            flaecheProjB: ringeFlaeche(projB),
            verhaeltnis: v,
          );
          final kanteA = max(bbA.width, bbA.height) * m.skalaA;
          final kanteB = max(bbB.width, bbB.height) * m.skalaB;
          expect(min(kanteA, kanteB),
              greaterThanOrEqualTo(kMindestKante),
              reason: '${p.$1}/${p.$2} bei ×$v: kleineres Land nur '
                  '${min(kanteA, kanteB).toStringAsFixed(1)} px');
        }
      }
    });

    test('jedes Übungspaar ist exakt darstellbar und nicht am Anschlag', () {
      // Die Wahrheit muss im Anzeige-Bereich liegen, sonst zeigt die
      // Auflösung eine gedeckelte statt der wahren Größe. Und sie soll mit
      // Luft vom Regler-Anschlag wegbleiben, sonst verrät die Position sie.
      for (final p in kUebungsPaare) {
        final r = _flaeche(p.$2) / _flaeche(p.$1);
        expect(r, inInclusiveRange(1 / kAnzeigeExaktBis, kAnzeigeExaktBis),
            reason: '${p.$1}/${p.$2}: ×$r liegt im gedämpften Bereich');
        expect(r, greaterThan(kVerhaeltnisMin * 2),
            reason: '${p.$1}/${p.$2}: ×$r klebt am unteren Anschlag');
        expect(r, lessThan(kVerhaeltnisMax / 2),
            reason: '${p.$1}/${p.$2}: ×$r klebt am oberen Anschlag');
      }
    });

    test('die Übungspaare decken das Spektrum ab', () {
      // Lauter Paare nahe ×1 wären als Übung wertlos: Weder Regler noch
      // Bühne ließen sich daran beurteilen.
      final sk = verhaeltnisSkala();
      final positionen = kUebungsPaare
          .map((p) => sk.positionVon(_flaeche(p.$2) / _flaeche(p.$1)))
          .toList()
        ..sort();
      expect(positionen.first, lessThan(0.25),
          reason: 'kein deutlich kleineres B dabei');
      expect(positionen.last, greaterThan(0.75),
          reason: 'kein deutlich größeres B dabei');
      // Keine Lücke über ein Viertel des Reglers.
      for (var i = 1; i < positionen.length; i++) {
        expect(positionen[i] - positionen[i - 1], lessThan(0.25),
            reason: 'Lücke zwischen ${positionen[i - 1]} und ${positionen[i]}');
      }
    });

    test('kein Land ist im Übungsmodus überrepräsentiert', () {
      final zaehler = <String, int>{};
      for (final p in kUebungsPaare) {
        zaehler[p.$1] = (zaehler[p.$1] ?? 0) + 1;
        zaehler[p.$2] = (zaehler[p.$2] ?? 0) + 1;
      }
      final zuOft = zaehler.entries.where((e) => e.value > 2).toList();
      expect(zuOft, isEmpty, reason: 'zu oft dabei: $zuOft');
    });

    testWidgets('was man sieht, ist was bewertet wird', (tester) async {
      // DER WICHTIGSTE TEST DES SPIELS. Gemessen wird die tatsächlich
      // gezeichnete Fläche beider Umrisse; ihr Verhältnis muss dem
      // eingestellten entsprechen — auch jetzt, wo A mitschrumpft. Jenseits
      // der Schwelle muss es genau die gedämpfte Anzeige sein.
      for (final p in [('DE', 'FR'), ('CL', 'NP'), ('ID', 'MN')]) {
        for (final verhaeltnis in [
          kVerhaeltnisMin, 0.2, 0.5, 1.0, 2.0, 3.5, 5.0,
          kVerhaeltnisMax,
        ]) {
          await _pumpeBuehne(tester, ringe, p, verhaeltnis);
          final g = SizeItUpMaler.letzteGeometrie!;
          final soll = anzeigeVerhaeltnis(verhaeltnis);
          expect(g.sichtbaresVerhaeltnis, closeTo(soll, soll * 0.01),
              reason: '${p.$1}/${p.$2} bei ×$verhaeltnis: gezeichnet wurde '
                  '×${g.sichtbaresVerhaeltnis.toStringAsFixed(3)}');
        }
      }
    });

    testWidgets('A und B bewegen sich gegenläufig und stetig', (tester) async {
      // Wächst B, darf A optisch zurückweichen — aber nie springen. Gezogen
      // wird in kleinen Schritten über den Anzeige-Bereich; keine Kante darf
      // sich dabei um mehr als ein paar Prozent je Schritt ändern.
      final sk = verhaeltnisSkala();
      const schritte = 60;
      Rect? vorA, vorB;
      double? vorLinie;
      double? ersteA, letzteA, ersteB, letzteB;
      for (var i = 0; i <= schritte; i++) {
        final v = sk.wertAn(sk.positionVon(kVerhaeltnisMin) +
            (sk.positionVon(kVerhaeltnisMax) - sk.positionVon(kVerhaeltnisMin)) *
                i / schritte);
        await _pumpeBuehne(tester, ringe, ('DE', 'FR'), v);
        final g = SizeItUpMaler.letzteGeometrie!;
        if (vorA != null) {
          expect((g.aRect.height - vorA.height).abs(),
              lessThan(vorA.height * 0.06), reason: 'A springt bei ×$v');
          expect((g.bRect.height - vorB!.height).abs(),
              lessThan(vorB.height * 0.06), reason: 'B springt bei ×$v');
          expect((g.linieY - vorLinie!).abs(), lessThan(6),
              reason: 'die Linie springt bei ×$v');
        }
        vorA = g.aRect;
        vorB = g.bRect;
        vorLinie = g.linieY;
        ersteA ??= g.aRect.height;
        ersteB ??= g.bRect.height;
        letzteA = g.aRect.height;
        letzteB = g.bRect.height;
      }
      // Gegenläufig: B ist gewachsen, A ist kleiner geworden.
      expect(letzteB!, greaterThan(ersteB!));
      expect(letzteA!, lessThan(ersteA!));
    });

    testWidgets('alles bleibt in der Bühne, die Linien sitzen an A und am Boden',
        (tester) async {
      for (final breite in [288.0, 380.0]) {
        for (final p in [
          ('DE', 'FR'), ('CL', 'NP'), ('NP', 'CL'), ('RU', 'CN'),
          ('LU', 'BE'), ('NZ', 'CL'), ('IS', 'FI'),
        ]) {
          for (final (verhaeltnis, tipp) in [
            (kVerhaeltnisMin, null),
            (1.0, null),
            (kVerhaeltnisMax, null),
            (1.0, kVerhaeltnisMax),
            (kVerhaeltnisMax, kVerhaeltnisMin),
          ]) {
            await _pumpeBuehne(tester, ringe, p, verhaeltnis,
                tipp: tipp, breite: breite);
            final g = SizeItUpMaler.letzteGeometrie!;
            final grund = '${p.$1}/${p.$2} ×$verhaeltnis Tipp $tipp '
                'auf $breite';
            for (final (name, r) in [
              ('A', g.aRect), ('B', g.bRect),
              if (g.tippRect != null) ('Tipp', g.tippRect!),
            ]) {
              expect(r.left, greaterThanOrEqualTo(g.buehne.left - 0.5),
                  reason: '$grund: $name links raus');
              expect(r.right, lessThanOrEqualTo(g.buehne.right + 0.5),
                  reason: '$grund: $name rechts raus');
              expect(r.top, greaterThanOrEqualTo(g.buehne.top - 0.5),
                  reason: '$grund: $name oben raus');
            }
            // Die gestrichelte Linie sitzt EXAKT auf der Oberkante von A —
            // nicht über dem höchsten der Umrisse, ohne Abstand.
            expect(g.linieY, closeTo(g.aRect.top, 0.01),
                reason: '$grund: Linie nicht an der Oberkante von A');
            expect(g.linieY, greaterThan(g.buehne.top),
                reason: '$grund: Linie oben raus');
            // Die Grundlinie ist die Unterkante ALLER Umrisse.
            for (final (name, r) in [
              ('A', g.aRect), ('B', g.bRect),
              if (g.tippRect != null) ('Tipp', g.tippRect!),
            ]) {
              expect(r.bottom, closeTo(g.grundlinieY, 0.01),
                  reason: '$grund: $name steht nicht auf der Grundlinie');
            }
            expect(g.grundlinieY, lessThan(g.buehne.bottom),
                reason: '$grund: Grundlinie unten raus');
          }
        }
      }
    });
  });
}

/// Pumpt die Bühne in fester Größe und lässt sie einmal zeichnen.
Future<void> _pumpeBuehne(
  WidgetTester tester,
  Map<String, List<List<Offset>>> ringe,
  Paar paar,
  double verhaeltnis, {
  double? tipp,
  double breite = 380,
}) async {
  SizeItUpMaler.letzteGeometrie = null;
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: breite,
          height: breite / 1.45,
          child: SizeItUpBuehne(
            ringeA: ringe[paar.$1]!,
            ringeB: ringe[paar.$2]!,
            nameA: paar.$1,
            nameB: paar.$2,
            verhaeltnis: verhaeltnis,
            tipp: tipp,
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
}
