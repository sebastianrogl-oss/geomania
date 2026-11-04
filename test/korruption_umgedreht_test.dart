import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/data/laender_daten.dart';
import 'package:geomania/l10n/spielkategorien_en.dart';

// Der Korruptions-Datensatz ist umgedreht: ein HOHER Wert bedeutet jetzt VIEL
// Korruption (vorher war es der CPI, bei dem ein hoher Wert wenig Korruption
// heißt). Die Spielmodi vergleichen nur Zahlen und haben keine eigene
// Vorstellung davon, welche Richtung "besser" ist — deshalb prüft dieser Test
// die Zahlen und das Label, nicht die Oberfläche.
//
// Am Gerät wäre das nur zu sehen, wenn die Tages-Kategorie zufällig
// Korruption ist; hier ist es jeden Lauf prüfbar.

CountryRanking _land(String iso2) =>
    countryRankings.firstWhere((c) => c.iso2 == iso2);

RankingCategory get _kat =>
    rankingCategories.firstWhere((k) => k.id == 'corruption');

void main() {
  test('korruptionsIndex ist durchgehend 100 minus CPI', () {
    expect(korruptionsIndex.length, cpiTransparency.length);
    for (final e in cpiTransparency.entries) {
      expect(korruptionsIndex[e.key], 100.0 - e.value,
          reason: '${e.key}: Umkehrung passt nicht zum Rohwert');
    }
  });

  test('ein hoher Wert bedeutet jetzt VIEL Korruption', () {
    // Dänemark ist im CPI das sauberste Land (90), Somalia das korrupteste
    // (11). Nach der Umkehrung muss sich das genau umdrehen.
    expect(korruptionsIndex['DK'], 10.0);
    expect(korruptionsIndex['SO'], 89.0);
    expect(korruptionsIndex['SO']!, greaterThan(korruptionsIndex['DK']!));
  });

  test('Spanne bleibt innerhalb der Index-Grenzen 0 bis 100', () {
    for (final v in korruptionsIndex.values) {
      expect(v, inInclusiveRange(0.0, 100.0));
    }
  });

  test('absteigend sortiert stehen die korruptesten Länder vorn', () {
    // Genau die Sortierung, die Ranking-Quiz und Länder-Ranking nutzen:
    // größter Wert zuerst (higherIsBetter == true). Dreht sich der Datensatz,
    // dreht sich die Reihenfolge mit — ohne dass an der Sortierung selbst
    // etwas geändert werden müsste.
    expect(_kat.higherIsBetter, isTrue);
    final sortiert = countryRankings
        .where((c) => _kat.getValue(c) != null)
        .toList()
      ..sort((a, b) => _kat.getValue(b)!.compareTo(_kat.getValue(a)!));
    expect(sortiert.first.iso2, 'SO');
    expect(sortiert.last.iso2, 'DK');
  });

  test('Higher/Lower-Vergleich dreht sich mit: Somalia > Dänemark', () {
    final so = _kat.getValue(_land('SO'))!;
    final dk = _kat.getValue(_land('DK'))!;
    expect(so > dk, isTrue,
        reason: 'Somalia muss beim Korruptionsniveau über Dänemark liegen');
  });

  test('Label benennt die Richtung und ist auf Englisch vorhanden', () {
    // "Korruptionsindex" mit Medaillen-Emoji las sich wie eine Auszeichnung,
    // also wie der CPI. Das Label ist die einzige Stelle, an der ein Spieler
    // die Richtung ablesen kann.
    expect(_kat.labelDe, 'Korruptionsniveau');
    expect(_kat.emoji, isNot('🏅'));
    expect(spielkategorienEn[_kat.labelDe], 'Corruption level');
  });
}
