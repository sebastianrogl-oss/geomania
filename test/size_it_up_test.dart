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
//   2. LAND A STEHT FEST, UND B LÄUFT NIE ÜBER DEN RAND. Das ist die
//      Mechanik; geht es schief, ist die Runde unspielbar.
//
// Gerechnet wird gegen die ECHTEN Umrisse aus assets/geo — ein Test mit
// Rechtecken würde genau die Fälle verfehlen, auf die es ankommt (Chile ist
// lang und dünn, Nepal breit und flach, Indonesien ein Archipel).

const _kSchirm = Size(412, 915);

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
      // Hängt an der Reglerspanne: dev ist ein Anteil an der Reglerlänge.
      // Wer kVerhaeltnisMin/Max ändert, ändert diese Zahlen mit.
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

    test('der Fehler-Faktor ist richtungslos', () {
      expect(fehlerFaktor(2, 1), closeTo(2, 1e-9));
      expect(fehlerFaktor(1, 2), closeTo(2, 1e-9));
      expect(fehlerFaktor(3, 3), closeTo(1, 1e-9));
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

    test('gleiche Fläche wird gleich groß gezeichnet', () {
      final m = buehneMasse(
        flaeche: const Size(300, 300),
        bboxA: const Rect.fromLTWH(0, 0, 1, 10),
        bboxB: const Rect.fromLTWH(0, 0, 3.1623, 3.1623),
        flaecheProjA: ringeFlaeche(lang),
        flaecheProjB: ringeFlaeche(kompakt),
      );
      final flaecheAGezeichnet = ringeFlaeche(lang) * m.skalaA * m.skalaA;
      final skalaB = m.skalaBFuer(1.0);
      final flaecheBGezeichnet = ringeFlaeche(kompakt) * skalaB * skalaB;
      expect(flaecheBGezeichnet / flaecheAGezeichnet, closeTo(1.0, 0.001));
    });

    test('die Fläche wächst linear mit dem Verhältnis', () {
      final m = buehneMasse(
        flaeche: const Size(300, 300),
        bboxA: const Rect.fromLTWH(0, 0, 1, 10),
        bboxB: const Rect.fromLTWH(0, 0, 3.1623, 3.1623),
        flaecheProjA: ringeFlaeche(lang),
        flaecheProjB: ringeFlaeche(kompakt),
      );
      final f1 = pow(m.skalaBFuer(1.0), 2);
      final f4 = pow(m.skalaBFuer(4.0), 2);
      // Die KANTE wächst mit der Wurzel, die FLÄCHE linear.
      expect(f4 / f1, closeTo(4.0, 0.001));
    });

    test('unbrauchbare Eingaben liefern eine leere Bühne statt zu werfen', () {
      for (final m in [
        buehneMasse(
            flaeche: Size.zero,
            bboxA: const Rect.fromLTWH(0, 0, 1, 1),
            bboxB: const Rect.fromLTWH(0, 0, 1, 1),
            flaecheProjA: 1,
            flaecheProjB: 1),
        buehneMasse(
            flaeche: const Size(300, 300),
            bboxA: const Rect.fromLTWH(0, 0, 1, 1),
            bboxB: const Rect.fromLTWH(0, 0, 1, 1),
            flaecheProjA: 0,
            flaecheProjB: 1),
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

    test('B läuft bei KEINER Reglerstellung über den Rand', () {
      // Die Zusage, die die Runde spielbar hält. Gerechnet für beide
      // Bildschirmgrößen und über den ganzen Regler.
      for (final schirm in [const Size(288, 300), const Size(380, 420)]) {
        for (final p in paare) {
          final projA = laeaProjektion(ringe[p.$1]!);
          final projB = laeaProjektion(ringe[p.$2]!);
          final m = buehneMasse(
            flaeche: schirm,
            bboxA: ringeBbox(projA)!,
            bboxB: ringeBbox(projB)!,
            flaecheProjA: ringeFlaeche(projA),
            flaecheProjB: ringeFlaeche(projB),
          );
          final bbB = ringeBbox(projB)!;
          final bbA = ringeBbox(projA)!;
          final sB = m.skalaBFuer(kVerhaeltnisMax);
          final breite = bbA.width * m.skalaA +
              schirm.width * kBuehneLuecke +
              bbB.width * sB;
          expect(breite, lessThanOrEqualTo(schirm.width + 0.5),
              reason: '${p.$1}/${p.$2} auf $schirm zu breit');
          expect(bbB.height * sB, lessThanOrEqualTo(schirm.height + 0.5),
              reason: '${p.$1}/${p.$2} auf $schirm zu hoch');
          expect(bbA.height * m.skalaA, lessThanOrEqualTo(schirm.height + 0.5),
              reason: '${p.$1}/${p.$2}: A zu hoch');
        }
      }
    });

    test('auch das kleinste B bleibt sichtbar', () {
      for (final p in paare) {
        final projA = laeaProjektion(ringe[p.$1]!);
        final projB = laeaProjektion(ringe[p.$2]!);
        final bbB = ringeBbox(projB)!;
        final m = buehneMasse(
          flaeche: const Size(288, 300),
          bboxA: ringeBbox(projA)!,
          bboxB: bbB,
          flaecheProjA: ringeFlaeche(projA),
          flaecheProjB: ringeFlaeche(projB),
        );
        final kante = max(bbB.width, bbB.height) *
            m.skalaBFuer(kVerhaeltnisMin);
        expect(kante, greaterThanOrEqualTo(kBMindestKante - 0.01),
            reason: '${p.$1}/${p.$2}: B am unteren Anschlag nur $kante px');
      }
    });

    test('jedes Übungspaar liegt im spielbaren Bereich', () {
      // Die Wahrheit muss auf dem Regler liegen, sonst ist die Runde nicht
      // lösbar — und sie soll nicht am Anschlag kleben, sonst verrät die
      // Position sie.
      for (final p in kUebungsPaare) {
        final r = _flaeche(p.$2) / _flaeche(p.$1);
        expect(r, greaterThan(kVerhaeltnisMin * 1.3),
            reason: '${p.$1}/${p.$2}: ×$r klebt am unteren Anschlag');
        expect(r, lessThan(kVerhaeltnisMax / 1.3),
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
      // eingestellten entsprechen. Weicht es ab, fährt die Auflösung eine
      // Größe an, die nicht zur Punktzahl passt — und das fiele niemandem auf.
      for (final p in [('DE', 'FR'), ('CL', 'NP'), ('ID', 'MN')]) {
        for (final verhaeltnis in [
          kVerhaeltnisMin, 0.5, 1.0, 2.0, 3.5, kVerhaeltnisMax,
        ]) {
          await _pumpeBuehne(tester, ringe, p, verhaeltnis);
          final g = SizeItUpMaler.letzteGeometrie!;
          expect(g.sichtbaresVerhaeltnis, closeTo(verhaeltnis, verhaeltnis * 0.01),
              reason: '${p.$1}/${p.$2} bei ×$verhaeltnis: gezeichnet wurde '
                  '×${g.sichtbaresVerhaeltnis.toStringAsFixed(3)}');
        }
      }
    });

    testWidgets('A steht fest, während B wandert', (tester) async {
      // Die Mechanik selbst: Bewegt sich A mit, ist der Vergleich wertlos.
      final gemessen = <double, Rect>{};
      for (final verhaeltnis in [kVerhaeltnisMin, 1.0, 3.0, kVerhaeltnisMax]) {
        await _pumpeBuehne(tester, ringe, ('DE', 'FR'), verhaeltnis);
        gemessen[verhaeltnis] = SizeItUpMaler.letzteGeometrie!.aRect;
      }
      final erste = gemessen.values.first;
      for (final e in gemessen.entries) {
        expect(e.value, erste,
            reason: 'A hat sich bei ×${e.key} verschoben oder verändert');
      }
    });

    testWidgets('B bleibt innerhalb der Bühne', (tester) async {
      // AUS DEN KONSTANTEN, nicht als Zahl hingeschrieben: Beim Verengen der
      // Reglerspanne von 8 auf 5 stand hier noch die 8, und der Test
      // behauptete einen Fehler, den es nicht gab — B lief dort über den
      // Rand, weil der Regler so weit gar nicht mehr geht.
      for (final p in [('DE', 'FR'), ('CL', 'NP'), ('RU', 'CN'), ('LU', 'BE')]) {
        for (final verhaeltnis in [
          kVerhaeltnisMin,
          1.0,
          kVerhaeltnisMax,
        ]) {
          await _pumpeBuehne(tester, ringe, p, verhaeltnis);
          final g = SizeItUpMaler.letzteGeometrie!;
          // Ein halber Pixel Toleranz für die Randstärke.
          expect(g.bRect.left, greaterThanOrEqualTo(g.buehne.left - 1),
              reason: '${p.$1}/${p.$2} ×$verhaeltnis links raus');
          expect(g.bRect.right, lessThanOrEqualTo(g.buehne.right + 1),
              reason: '${p.$1}/${p.$2} ×$verhaeltnis rechts raus');
          expect(g.bRect.top, greaterThanOrEqualTo(g.buehne.top - 1),
              reason: '${p.$1}/${p.$2} ×$verhaeltnis oben raus');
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
}) async {
  SizeItUpMaler.letzteGeometrie = null;
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: _kSchirm.width - 32,
          height: 360,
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
