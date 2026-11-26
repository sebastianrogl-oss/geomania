import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/data/laender_daten.dart';
import 'package:geomania/l10n/spielkategorien_en.dart';
import 'package:geomania/services/skala_service.dart';

// Der zweite Kategorien-Tausch: "Jahresniederschlag" kommt dazu,
// "Staatsschulden" fällt weg. Beides betrifft Higher/Lower, das große
// Schätzen, das Ranking-Quiz und das Länder-Ranking im Lernpfad.
//
// Die Verdrahtung aller Kategorien (beide Dispatcher, englische Labels,
// eindeutige Emojis) prüft schon kategorie_dichte_test.dart für die ganze
// Liste — hier steht nur, was speziell an dieser Kategorie hängt.

RankingCategory? _kat(String id) =>
    rankingCategories.cast<RankingCategory?>().firstWhere(
          (k) => k?.id == id,
          orElse: () => null,
        );

void main() {
  group('Jahresniederschlag', () {
    test('Kategorie existiert mit Name, Einheit und Emoji', () {
      final kat = _kat('precipitation');
      expect(kat, isNotNull);
      expect(kat!.labelDe, 'Jahresniederschlag');
      expect(kat.unit, 'mm/Jahr');
      expect(kat.emoji, '🌧️');
    });

    test('184 Länder mit Wert, die 13 bewusst leeren haben keinen', () {
      final kat = _kat('precipitation')!;
      final mit = countryRankings.where((c) => kat.getValue(c) != null);
      expect(mit.length, 184);
      // Nur echte Landesmittel — Tuvalu und Kiribati hätten Stationswerte,
      // die neben den Flächenmitteln nicht vergleichbar wären.
      const ohneWert = {
        'XK', 'AD', 'LI', 'MC', 'SM', 'VA', 'TO',
        'FM', 'PW', 'MH', 'NR', 'KI', 'TV',
      };
      final ohne = countryRankings
          .where((c) => kat.getValue(c) == null)
          .map((c) => c.iso2)
          .toSet();
      expect(ohne, ohneWert);
    });

    test('jeder Schlüssel des Datensatzes ist ein Land der App', () {
      final isos = countryRankings.map((c) => c.iso2).toSet();
      final fremd =
          jahresniederschlag.keys.where((k) => !isos.contains(k)).toList();
      expect(fremd, isEmpty, reason: 'unbekannte Codes: $fremd');
    });

    test('ergänzte Länder und Extremwerte', () {
      expect(jahresniederschlag['RS'], 896);
      expect(jahresniederschlag['TW'], 2502);
      expect(jahresniederschlag['ME'], 1305);
      final kat = _kat('precipitation')!;
      final sortiert = countryRankings
          .where((c) => kat.getValue(c) != null)
          .toList()
        ..sort((a, b) => kat.getValue(b)!.compareTo(kat.getValue(a)!));
      expect(sortiert.first.iso2, 'CO');
      expect(sortiert.last.iso2, 'EG');
    });

    test('Skala ist linear, fest 0–3500 und trägt jeden Wert', () {
      expect(SkalaService.kLogKategorien, isNot(contains('precipitation')));
      for (final v in jahresniederschlag.values) {
        final sk = SkalaService.fuerRankingId('precipitation', v, 42);
        expect(sk.min, 0);
        expect(sk.max, 3500);
        expect(sk.logarithmisch, isFalse);
        expect(v, inInclusiveRange(sk.min, sk.max));
      }
      final runde = SkalaService.ausRundenWerten(
          'precipitation', [18.1, 700, 1110, 1537, 3240]);
      expect(runde.logarithmisch, isFalse);
      expect(runde.min, greaterThanOrEqualTo(0));
    });

    test('Anzeige ganzzahlig mit Einheit', () {
      final sk = SkalaService.fuerRankingId('precipitation', 1000);
      expect(sk.format(1537), contains('mm/Jahr'));
      expect(sk.format(18.1), startsWith('18 '));
    });

    test('Gleichstände bleiben klein (Kriterium Länder-Ranking)', () {
      final anzahl = <double, int>{};
      for (final v in jahresniederschlag.values) {
        anzahl[v] = (anzahl[v] ?? 0) + 1;
      }
      final groessterBlock = anzahl.values.reduce((a, b) => a > b ? a : b);
      expect(groessterBlock, lessThanOrEqualTo(7));
      expect(jahresniederschlag.length, greaterThanOrEqualTo(150));
    });

    test('Übersetzungen vorhanden', () {
      expect(spielkategorienEn['Jahresniederschlag'], 'Annual precipitation');
      expect(spielkategorienEn['mm/Jahr'], 'mm/year');
    });
  });

  group('Staatsschulden sind entfernt', () {
    test('keine Kategorie mit der ID debt', () {
      expect(_kat('debt'), isNull);
      expect(rankingCategories.map((k) => k.labelDe),
          isNot(contains('Staatsschulden')));
    });

    test('SkalaService kennt die ID nicht mehr', () {
      expect(() => SkalaService.fuerRankingId('debt', 50.0),
          throwsArgumentError);
    });
  });
}
