import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/l10n/spielkategorien_en.dart';
import 'package:geomania/services/skala_service.dart';

// Der Kategorien-Tausch: "Bevölkerungsdichte" kommt dazu, "Inflationsrate"
// fällt weg. Beides betrifft Higher/Lower, das große Schätzen und das
// Ranking-Quiz — die alle dieselbe Liste [rankingCategories] lesen.
//
// Die letzte Gruppe ist die eigentliche Absicherung: eine Kategorie ist erst
// fertig eingebaut, wenn auch beide Dispatcher in SkalaService sie kennen. Die
// sprechen über IDs, nicht über die Liste, und würden ein halb eingebautes
// 'density' sonst erst im laufenden Spiel bemerken.

RankingCategory? _kat(String id) =>
    rankingCategories.cast<RankingCategory?>().firstWhere(
          (k) => k?.id == id,
          orElse: () => null,
        );

void main() {
  group('Bevölkerungsdichte', () {
    test('Kategorie existiert mit Einheit und Emoji', () {
      final kat = _kat('density');
      expect(kat, isNotNull);
      expect(kat!.unit, 'Einw./km²');
      expect(kat.emoji, isNotEmpty);
      expect(kat.higherIsBetter, isTrue);
    });

    test('jedes Land im Datensatz hat einen Wert', () {
      final kat = _kat('density')!;
      final ohne =
          countryRankings.where((c) => kat.getValue(c) == null).toList();
      expect(ohne, isEmpty,
          reason: 'ohne Dichte: ${ohne.map((c) => c.iso2).join(', ')}');
    });

    test('Wert ist Einwohner geteilt durch Fläche', () {
      // Die Dichte wird aus den beiden Feldern derselben Liste gerechnet statt
      // als eigener Datensatz gepflegt — genau deshalb kann sie den
      // Kategorien "Bevölkerung" und "Fläche" nie widersprechen.
      final kat = _kat('density')!;
      for (final c in countryRankings) {
        expect(kat.getValue(c), closeTo(c.population! / c.area!, 1e-9),
            reason: c.iso2);
      }
    });

    test('Extremwerte: Monaco oben, Mongolei unten', () {
      final kat = _kat('density')!;
      final sortiert = List.of(countryRankings)
        ..sort((a, b) => kat.getValue(b)!.compareTo(kat.getValue(a)!));
      expect(sortiert.first.iso2, 'MC');
      expect(sortiert.last.iso2, 'MN');
      // Die Spanne, auf die sich der Kommentar in country_rankings.dart und
      // der Deckel in SkalaService.bevoelkerungsdichte beziehen. Schlägt an,
      // wenn ein neuer Bevölkerungs-/Flächen-Jahrgang sie sprengt.
      expect(kat.getValue(sortiert.first)!, lessThan(25000));
      expect(kat.getValue(sortiert.last)!, greaterThan(1.0));
    });

    test('Skala trägt jeden Wert des Datensatzes — auch die Ausreißer', () {
      final kat = _kat('density')!;
      for (final c in countryRankings) {
        final v = kat.getValue(c)!;
        for (final seed in [null, 1, 7, 42]) {
          final sk = SkalaService.fuerRankingId('density', v, seed);
          expect(sk.min, lessThan(sk.max), reason: '${c.iso2} seed=$seed');
          // Der echte Wert muss auf dem Regler erreichbar sein, sonst ist die
          // Frage nicht lösbar.
          expect(v, inInclusiveRange(sk.min, sk.max),
              reason: '${c.iso2} ($v) liegt außerhalb ${sk.min}..${sk.max}');
          expect(sk.format(v), isNotEmpty);
        }
      }
    });

    test('kleine Dichten bleiben unterscheidbar (eine Nachkommastelle)', () {
      final sk = SkalaService.fuerRankingId('density', 3.5);
      // Mongolei 2,2 / Namibia 3,2 / Australien 3,5 dürfen nicht alle
      // dieselbe Zahl anzeigen — sonst ist eine Higher/Lower-Frage zwischen
      // ihnen nicht entscheidbar.
      expect(sk.format(2.2), isNot(sk.format(3.2)));
      expect(sk.format(3.2), isNot(sk.format(3.5)));
    });

    test('Rundenskala ist logarithmisch', () {
      // Eine typische Runde: vier normale Länder und ein Stadtstaat.
      final sk = SkalaService.ausRundenWerten(
          'density', [2.2, 94.0, 233.0, 516.0, 8292.4]);
      expect(sk.logarithmisch, isTrue);
      expect(sk.min, greaterThan(0));
      // Verhältnis-Bewertung: der doppelte Wert kostet überall gleich viel,
      // egal ob bei 4 oder bei 4000 Einw./km². Linear wären die vier normalen
      // Länder neben Singapur nicht mehr auseinanderzuhalten.
      expect(sk.abstand(4.0, 8.0), closeTo(sk.abstand(4000, 8000), 0.01));
    });

    test('Label und Einheit sind auf Englisch vorhanden', () {
      expect(spielkategorienEn['Bevölkerungsdichte'], 'Population density');
      expect(spielkategorienEn['Einw./km²'], isNotNull);
    });
  });

  group('Inflationsrate ist entfernt', () {
    test('keine Kategorie mit der ID inflation', () {
      expect(_kat('inflation'), isNull);
      expect(rankingCategories.map((k) => k.labelDe),
          isNot(contains('Inflationsrate')));
    });

    test('SkalaService kennt die ID nicht mehr', () {
      expect(() => SkalaService.fuerRankingId('inflation', 5.0),
          throwsArgumentError);
    });

    test('inflation zählt nicht mehr als Prozent- oder Log-Kategorie', () {
      expect(SkalaService.istProzentKategorie('inflation'), isFalse);
      expect(SkalaService.kLogKategorien, isNot(contains('inflation')));
    });
  });

  group('Verdrahtung bleibt vollständig', () {
    test('jede Kategorie hat eine adaptive Skala und eine Rundenskala', () {
      for (final kat in rankingCategories) {
        final beispiel = countryRankings
            .map(kat.getValue)
            .whereType<double>()
            .where((v) => v > 0)
            .toList();
        expect(beispiel, isNotEmpty, reason: '${kat.id} hat keine Werte');
        final sk = SkalaService.fuerRankingId(kat.id, beispiel.first);
        expect(sk.format(beispiel.first), isNotEmpty, reason: kat.id);
        final runde =
            SkalaService.ausRundenWerten(kat.id, beispiel.take(5).toList());
        expect(runde.min, lessThan(runde.max), reason: kat.id);
      }
    });

    test('jedes Kategorie-Label hat eine englische Fassung', () {
      for (final kat in rankingCategories) {
        expect(spielkategorienEn[kat.labelDe], isNotNull,
            reason: 'englische Fassung fehlt für "${kat.labelDe}"');
      }
    });

    test('Kategorie-IDs und Emojis sind eindeutig', () {
      final ids = rankingCategories.map((k) => k.id).toList();
      expect(ids.toSet().length, ids.length);
      final emojis = rankingCategories.map((k) => k.emoji).toList();
      expect(emojis.toSet().length, emojis.length,
          reason: 'doppeltes Emoji in rankingCategories');
    });

    test('genug Kategorien für jede Runde, die mehrere auf einmal braucht',
        () {
      // Das Kategorien-Zuordnungsspiel und das Länder-Ranking ziehen mehrere
      // verschiedene Kategorien pro Runde aus derselben Liste. Der Tausch
      // (eine raus, eine rein) lässt die Zahl gleich; dieser Test schlägt an,
      // wenn eine künftige Entfernung sie unter das Nötige drückt.
      expect(rankingCategories.length, greaterThanOrEqualTo(12));
    });
  });
}
