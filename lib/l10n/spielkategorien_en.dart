// Übersetzungen für die Vergleichskategorie-Labels, die von DREI Stellen
// geteilt werden: _SpielKategorie (station_session_service.dart, 7
// Kategorien für Sortier-Spiel/Preis-Schätzen im Lernpfad) und
// RankingCategory (country_rankings.dart, die Kategorien für Higher/Lower,
// Ranking-Quiz und die Preis-Schätzen-Tages-Challenge). Beide Klassen nutzen
// denselben t()-Getter-Mechanismus, daher genügt eine gemeinsame Map.
const Map<String, String> spielkategorienEn = {
  'Bevölkerung': 'Population',
  'BIP gesamt': 'Total GDP',
  'BIP pro Kopf': 'GDP per capita',
  'Fläche': 'Area',
  'Lebenserwartung': 'Life expectancy',
  'Küstenlänge': 'Coastline',
  'Küstenlinie': 'Coastline',
  'Mindestlohn': 'Minimum wage',
  'Internetgeschwindigkeit': 'Internet speed',
  'Korruptionsniveau': 'Corruption level',
  'Pressefreiheitsindex': 'Press freedom index',
  'Glücksindex': 'Happiness index',
  'Tourismuseinnahmen': 'Tourism revenue',
  'Militärausgaben': 'Military spending',
  'Geburtenrate': 'Birth rate',
  'Waldanteil': 'Forest cover',
  'Alkoholkonsum': 'Alcohol consumption',
  'Olympia-Medaillen': 'Olympic medals',
  'Höchster Punkt': 'Highest point',
  'Bevölkerungsdichte': 'Population density',
  'Jahresniederschlag': 'Annual precipitation',

  // Einheiten, die bis zuletzt ohne englische Fassung waren. "% BIP" braucht
  // das Länder-Ranking, die übrigen vier erscheinen in Higher/Lower und im
  // Ranking-Quiz.
  '% BIP': '% of GDP',
  'Mrd. USD': 'B USD',
  'Kinder/Frau': 'children/woman',
  'L/Kopf': 'L/person',
  'Medaillen': 'medals',

  'Einwohner': 'people',
  'Jahre': 'years',
  'USD/Monat': 'USD/month',
  'Einw./km²': 'people/km²',
  'mm/Jahr': 'mm/year',

  // Gleich geschrieben in beiden Sprachen. Die Einträge stehen trotzdem hier:
  // Ein Schlüssel, der fehlt, weil die Übersetzung zufällig dasselbe Wort
  // ist, sieht genauso aus wie einer, den jemand vergessen hat — und
  // test/uebersetzungen_vollstaendig_test.dart kann die beiden nicht
  // unterscheiden.
  'km': 'km',
  'km²': 'km²',
};
