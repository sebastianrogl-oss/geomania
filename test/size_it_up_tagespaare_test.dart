import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/data/size_it_up_pool.dart';
import 'package:geomania/services/geo_umrisse.dart';
import 'package:geomania/services/size_it_up.dart';
import 'package:geomania/services/size_it_up_tagespaare.dart';

// ── Size It Up: die Tagespaare ───────────────────────────────────────────────
//
// Die Ziehung muss jeden Tag fünf spielbare Paare liefern — nicht nur heute,
// sondern über Monate. Geprüft wird ein ganzes Jahr, und jedes Paar daraus
// wird gegen die echten Umrisse auf der 320-Pixel-Bühne gerechnet.

double _flaeche(String iso) =>
    countryRankings.firstWhere((c) => c.iso2 == iso).area ?? 0;

/// Die Tage eines Jahres.
List<DateTime> _jahr() {
  final start = DateTime(2027, 1, 1);
  return [
    for (var i = 0; i < 365; i++)
      () {
        final d = DateTime(start.year, start.month, start.day + i);
        return d;
      }(),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final jahr = _jahr();
  final tage = {for (final s in jahr) s: sizeItUpTagespaare(s)};

  group('Die Ziehung', () {
    test('gleicher Tag, gleiche Paare', () {
      expect(sizeItUpTagespaare(DateTime(2027, 11, 22, 8)), sizeItUpTagespaare(DateTime(2027, 11, 22, 23)));
    });

    test('jeden Tag eines Jahres fünf Paare', () {
      for (final e in tage.entries) {
        expect(e.value.length, kSizeItUpRunden, reason: 'Seed ${e.key}');
      }
    });

    test('kein Land zweimal am selben Tag', () {
      for (final e in tage.entries) {
        final laender = e.value.expand((p) => [p.$1, p.$2]).toList();
        expect(laender.toSet().length, laender.length, reason: 'Seed ${e.key}');
      }
    });

    test('jedes Verhältnis im spielbaren Rahmen, nie fast gleich groß', () {
      for (final paare in tage.values) {
        for (final p in paare) {
          final r = paarVerhaeltnis(p);
          final faktor = max(r, 1 / r);
          expect(faktor, greaterThanOrEqualTo(kPaarVerhaeltnisMin),
              reason: '$p ×$r');
          expect(faktor, lessThanOrEqualTo(kPaarVerhaeltnisMax),
              reason: '$p ×$r');
          // Und damit exakt darstellbar, mit Luft zum Anschlag.
          expect(r, inInclusiveRange(1 / kAnzeigeExaktBis, kAnzeigeExaktBis));
        }
      }
    });

    test('nie gestreckt gegen kompakt', () {
      for (final paare in tage.values) {
        for (final p in paare) {
          expect(
              formenVertraeglich(kSizeItUpPool[p.$1]!, kSizeItUpPool[p.$2]!),
              isTrue,
              reason: '$p');
        }
      }
    });

    test('jeder Tag hat ein leichtes, ein mittleres und ein schweres Paar', () {
      for (final e in tage.entries) {
        final faktoren = [
          for (final p in e.value)
            () {
              final r = paarVerhaeltnis(p);
              return max(r, 1 / r);
            }(),
        ];
        for (final band in kPaarBaender) {
          expect(faktoren.any((f) => f >= band.$1 && f < band.$2), isTrue,
              reason: 'Seed ${e.key}: kein Paar in $band ($faktoren)');
        }
      }
    });

    test('B ist mal größer, mal kleiner', () {
      var groesser = 0, kleiner = 0;
      for (final paare in tage.values) {
        for (final p in paare) {
          paarVerhaeltnis(p) > 1 ? groesser++ : kleiner++;
        }
      }
      final anteil = groesser / (groesser + kleiner);
      expect(anteil, inInclusiveRange(0.4, 0.6));
    });

    test('über Wochen genug Abwechslung', () {
      // Dasselbe Paar (in welcher Richtung auch immer) kommt innerhalb von
      // 30 Tagen nie wieder (jedes Band hat seinen festen Durchlauf), und
      // fast jedes Pool-Land kommt im Jahr vor.
      final gesehen = <String, int>{};
      var wiederholungen = 0;
      for (var i = 0; i < jahr.length; i++) {
        for (final p in tage[jahr[i]]!) {
          final schluessel = ([p.$1, p.$2]..sort()).join('-');
          final zuletzt = gesehen[schluessel];
          if (zuletzt != null && i - zuletzt < 30) wiederholungen++;
          gesehen[schluessel] = i;
        }
      }
      expect(wiederholungen, 0,
          reason: '$wiederholungen Wiederholungen innerhalb von 30 Tagen');

      final laender =
          tage.values.expand((t) => t).expand((p) => [p.$1, p.$2]).toSet();
      expect(laender.length, greaterThan(kSizeItUpPool.length * 0.9),
          reason: 'nur ${laender.length} von ${kSizeItUpPool.length} Ländern');
    });
  });

  group('Gegen die echten Umrisse', () {
    late Map<String, List<List<Offset>>> ringe;
    final proj = <String, List<List<Offset>>>{};

    setUpAll(() async {
      ringe = await ladeGeoRinge();
      await ladeFeineUmrisse(ringe, kSizeItUpPool.keys);
      for (final iso in kSizeItUpPool.keys) {
        proj[iso] = laeaProjektion(ringe[iso]!);
      }
    });

    test('die Formklassen stimmen mit den Umrissen überein', () {
      for (final e in kSizeItUpPool.entries) {
        final p = proj[e.key]!;
        final bb = ringeBbox(p)!;
        final ges = ringeFlaeche(p);
        final insel = p.map(ringFlaeche).reduce(max) / ges;
        final streckung =
            max(bb.width, bb.height) / min(bb.width, bb.height);
        final fuellgrad = ges / (bb.width * bb.height);
        final erwartet = (streckung >= 2.4 || fuellgrad < 0.25)
            ? SizeItUpForm.gestreckt
            : (streckung <= 1.4 && fuellgrad >= 0.5)
                ? SizeItUpForm.kompakt
                : SizeItUpForm.normal;
        expect(e.value, erwartet,
            reason: '${e.key}: Streckung ${streckung.toStringAsFixed(2)}, '
                'Füllgrad ${fuellgrad.toStringAsFixed(2)}');
        expect(insel, greaterThanOrEqualTo(0.55),
            reason: '${e.key} ist zerstückelt');
        expect(_flaeche(e.key), greaterThanOrEqualTo(20000), reason: e.key);
      }
    });

    test('jedes Paar des Jahres passt auf die 320er-Bühne', () {
      // Bei der Wahrheit, mit einem Tipp an beiden Enden des Reglers, und
      // das kleinere Land behält am Anschlag eine sichtbare Kante.
      const schirm = Size(288, 170);
      final geprueft = <String>{};
      for (final paare in tage.values) {
        for (final p in paare) {
          if (!geprueft.add('${p.$1}-${p.$2}')) continue;
          final pa = proj[p.$1]!, pb = proj[p.$2]!;
          final bbA = ringeBbox(pa)!, bbB = ringeBbox(pb)!;
          for (final v in [kVerhaeltnisMin, paarVerhaeltnis(p), kVerhaeltnisMax]) {
            for (final tipp in [null, kVerhaeltnisMin, kVerhaeltnisMax]) {
              final m = buehneMasse(
                flaeche: schirm,
                bboxA: bbA,
                bboxB: bbB,
                flaecheProjA: ringeFlaeche(pa),
                flaecheProjB: ringeFlaeche(pb),
                verhaeltnis: v,
                tipp: tipp,
              );
              final breite = bbA.width * m.skalaA +
                  schirm.width * kBuehneLuecke +
                  bbB.width * max(m.skalaB, m.skalaTipp ?? 0);
              expect(breite, lessThanOrEqualTo(schirm.width + 0.5),
                  reason: '$p ×$v Tipp $tipp zu breit');
              expect(bbB.height * max(m.skalaB, m.skalaTipp ?? 0),
                  lessThanOrEqualTo(schirm.height + 0.5),
                  reason: '$p ×$v Tipp $tipp zu hoch');
              if (tipp == null && v != paarVerhaeltnis(p)) {
                final kanteA = max(bbA.width, bbA.height) * m.skalaA;
                final kanteB = max(bbB.width, bbB.height) * m.skalaB;
                expect(min(kanteA, kanteB),
                    greaterThanOrEqualTo(kMindestKante),
                    reason: '$p bei ×$v: kleineres Land nur '
                        '${min(kanteA, kanteB).toStringAsFixed(1)} px');
              }
            }
          }
        }
      }
    });
  });
}
