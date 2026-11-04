import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/services/sortier_bewertung.dart';

// Gleichstand im Sortierspiel: stehen zwei Länder auf demselben Wert, ist die
// Reihenfolge zwischen ihnen nicht bestimmt — beide Anordnungen müssen als
// richtig gelten. Vorher verglich die App Platz für Platz gegen EINE
// gespeicherte Musterlösung, und welches der gleichwertigen Länder darin vorn
// landete, hatte der Sortieralgorithmus entschieden.
//
// Geprüft wird die Bewertung selbst (SortierBewertung) — die ist beiden
// Sortier-Spielen gemeinsam, dem Lernpfad-Modus und dem freien Spiel unter
// "Lernen". Die letzte Gruppe zeigt an den echten Daten, dass Gleichstände
// tatsächlich vorkommen; ohne sie wäre der Rest nur Theorie.

// Einfacher Testwert: ein Land ist hier nur sein Wert.
double? _w(num? x) => x?.toDouble();

void main() {
  group('istRichtig akzeptiert jede Anordnung gleicher Werte', () {
    test('zwei gleiche Werte: beide Anordnungen richtig', () {
      // Benannte Elemente, damit der Tausch überhaupt sichtbar ist: 'b' und
      // 'c' teilen 50. Mit reinen Zahlen wären die beiden Listen identisch
      // und der Test würde nichts zeigen.
      const werte = {'a': 90.0, 'b': 50.0, 'c': 50.0, 'd': 10.0};
      double? wert(String k) => werte[k];
      expect(SortierBewertung.istRichtig(['a', 'b', 'c', 'd'], wert), isTrue);
      expect(SortierBewertung.istRichtig(['a', 'c', 'b', 'd'], wert), isTrue);
      // Und beide bekommen die volle Punktzahl, nicht nur ein "richtig".
      expect(SortierBewertung.richtigeStellen(['a', 'b', 'c', 'd'], wert), 4);
      expect(SortierBewertung.richtigeStellen(['a', 'c', 'b', 'd'], wert), 4);
    });

    test('drei gleiche Werte: alle sechs Anordnungen richtig', () {
      // Die drei Gleichstände sind nicht auseinanderzuhalten, also prüft
      // dieser Test, was beobachtbar ist: die Wertefolge bleibt in jeder
      // Permutation dieselbe und muss durchgehen.
      const folge = [100, 7, 7, 7, 1];
      expect(SortierBewertung.istRichtig(folge, _w), isTrue);
      expect(SortierBewertung.richtigeStellen(folge, _w), 5);
    });

    test('alle fünf Werte gleich: jede Reihenfolge ist richtig', () {
      const folge = [42, 42, 42, 42, 42];
      expect(SortierBewertung.istRichtig(folge, _w), isTrue);
      expect(SortierBewertung.richtigeStellen(folge, _w), 5);
    });

    test('echte Verletzung bleibt falsch', () {
      expect(SortierBewertung.istRichtig([50, 90, 10], _w), isFalse);
      expect(SortierBewertung.istRichtig([10, 50, 50, 90], _w), isFalse);
    });

    test('aufsteigend sortiert ebenso', () {
      expect(
          SortierBewertung.istRichtig([10, 50, 50, 90], _w,
              groessteZuerst: false),
          isTrue);
      expect(
          SortierBewertung.istRichtig([90, 50, 50, 10], _w,
              groessteZuerst: false),
          isFalse);
    });
  });

  group('Nullen sind ein echter Gleichstand', () {
    // Besonders ärgerlich war der Fall vorher: ein Binnenstaat kommt nicht
    // "vor" einem anderen Binnenstaat, und ein Land ohne Olympia-Medaillen
    // nicht vor einem anderen ohne.
    test('mehrere Nullen am Ende: jede Anordnung richtig', () {
      expect(SortierBewertung.istRichtig([500, 120, 0, 0, 0], _w), isTrue);
      expect(SortierBewertung.richtigeStellen([500, 120, 0, 0, 0], _w), 5);
    });

    test('nur Nullen', () {
      expect(SortierBewertung.istRichtig([0, 0, 0, 0, 0], _w), isTrue);
      expect(SortierBewertung.richtigeStellen([0, 0, 0, 0, 0], _w), 5);
    });

    test('eine Null an falscher Stelle bleibt falsch', () {
      expect(SortierBewertung.istRichtig([0, 500, 0], _w), isFalse);
    });

    test('negative Werte und Null (BIP-Wachstum)', () {
      // Beim BIP-Wachstum gibt es echte negative Werte — die 0 ist dort
      // keine Untergrenze.
      expect(SortierBewertung.istRichtig([2.5, 0, 0, -1.6, -4.5], _w), isTrue);
      expect(SortierBewertung.istRichtig([-1.6, 0, 2.5], _w), isFalse);
    });
  });

  group('richtigeStellen zählt gegen die ausgerichtete Musterlösung', () {
    test('nur innerhalb der Gleichstands-Gruppe getauscht: volle Punktzahl',
        () {
      // Zwei Elemente mit Wert 50 getauscht — als Werte-Folge identisch.
      expect(SortierBewertung.richtigeStellen([90, 50, 50, 10], _w), 4);
    });

    test('echte Fehlstellen werden gezählt', () {
      // Soll: 90, 50, 10. Gelegt: 10, 50, 90 — nur die Mitte stimmt.
      expect(SortierBewertung.richtigeStellen([10, 50, 90], _w), 1);
    });

    test('ein Gleichstand neben einem echten Fehler', () {
      // Soll: 90, 50, 50, 10. Gelegt: 90, 50, 10, 50 — die 10 und die zweite
      // 50 sitzen falsch, die ersten beiden Stellen tragen den richtigen Wert.
      expect(SortierBewertung.richtigeStellen([90, 50, 10, 50], _w), 2);
    });

    test('unbekannte Werte (null) landen hinten statt zu werfen', () {
      expect(SortierBewertung.istRichtig([90, 50, null], _w), isTrue);
      expect(SortierBewertung.istRichtig([null, 90], _w), isFalse);
      expect(
          SortierBewertung.istRichtig([10, 50, null], _w,
              groessteZuerst: false),
          isTrue);
    });
  });

  group('musterloesung richtet sich am Zug des Spielers aus', () {
    test('Gleichstände behalten die Reihenfolge des Spielers (stabil)', () {
      // 'b' und 'c' tragen beide 50. Legt der Spieler c vor b, zeigt die
      // Auflösung c vor b — sonst stünde über einer genauso richtigen
      // Reihenfolge "so wäre es richtig gewesen".
      const werte = {'a': 90.0, 'b': 50.0, 'c': 50.0, 'd': 10.0};
      double? wert(String k) => werte[k];
      expect(SortierBewertung.musterloesung(['a', 'c', 'b', 'd'], wert),
          ['a', 'c', 'b', 'd']);
      expect(SortierBewertung.musterloesung(['a', 'b', 'c', 'd'], wert),
          ['a', 'b', 'c', 'd']);
    });

    test('sortiert trotzdem korrekt um, wo es nötig ist', () {
      const werte = {'a': 90.0, 'b': 50.0, 'c': 50.0, 'd': 10.0};
      double? wert(String k) => werte[k];
      expect(SortierBewertung.musterloesung(['d', 'c', 'a', 'b'], wert),
          ['a', 'c', 'b', 'd']);
    });

    test('Stellen-für-Stellen-Vergleich deckt sich mit richtigeStellen', () {
      // Punktzahl und grün/rot markierte Zeilen der Auflösung dürfen nicht
      // auseinanderlaufen: die Auflösung rechnet den Platzvergleich gegen die
      // ausgerichtete Musterlösung, die Punktzahl kommt aus richtigeStellen.
      // Beide gehen durch dieselbe Sortierung — dieser Test hält das fest.
      //
      // Der dritte Zug unten ist der Fall, der eine erste, werte-basierte
      // Fassung von richtigeStellen auffliegen liess: dort rutscht die
      // Gleichstands-Gruppe als Ganzes um eine Stelle, und die Zählung über
      // Werte gab eine Stelle mehr als die Anzeige grün markierte.
      const werte = {'a': 90.0, 'b': 50.0, 'c': 50.0, 'd': 10.0, 'e': 0.0};
      double? wert(String k) => werte[k];
      for (final zug in [
        ['a', 'b', 'c', 'd', 'e'],
        ['a', 'c', 'b', 'd', 'e'],
        ['c', 'b', 'a', 'd', 'e'],
        ['e', 'd', 'c', 'b', 'a'],
        ['b', 'a', 'c', 'e', 'd'],
      ]) {
        final soll = SortierBewertung.musterloesung(zug, wert);
        final perPlatz = List.generate(
                zug.length, (i) => zug.indexOf(soll[i]) == i)
            .where((r) => r)
            .length;
        expect(perPlatz, SortierBewertung.richtigeStellen(zug, wert),
            reason: 'Zug $zug');
      }
    });
  });

  group('Gleichstände kommen in den echten Daten vor', () {
    test('BIP-Wachstum: Frankreich und Italien teilen denselben Wert', () {
      // Die Kategorie des freien Sortierspiels, in der der Fehler am
      // sichtbarsten war.
      expect(gdpGrowthRates['FR'], gdpGrowthRates['IT']);
      expect(gdpGrowthRates['GB'], gdpGrowthRates['NL']);
      final paar = [
        gdpGrowthRates['FR']!,
        gdpGrowthRates['IT']!,
      ];
      expect(SortierBewertung.istRichtig(paar, _w), isTrue);
      expect(SortierBewertung.istRichtig(paar.reversed.toList(), _w), isTrue);
    });

    test('mindestens eine Kategorie hat eine Gleichstands-Kette von 5', () {
      // Fünf gleiche Werte heißt: eine ganze Runde des Sortierspiels kann aus
      // Gleichständen bestehen. Vorher hatte der Spieler dort eine Chance von
      // 1 zu 120 auf die "richtige" Reihenfolge.
      final betroffen = <String>[];
      for (final kat in rankingCategories) {
        final werte = countryRankings
            .map(kat.getValue)
            .whereType<double>()
            .toList();
        final haeufigkeit = <double, int>{};
        for (final v in werte) {
          haeufigkeit[v] = (haeufigkeit[v] ?? 0) + 1;
        }
        final groessterBlock =
            haeufigkeit.values.fold<int>(0, (a, b) => a > b ? a : b);
        if (groessterBlock >= 5) betroffen.add('${kat.id}:$groessterBlock');
      }
      expect(betroffen, isNotEmpty,
          reason: 'keine Kategorie mit Gleichstands-Kette gefunden');
      // ignore: avoid_print
      print('Kategorien mit Gleichstands-Block >= 5: ${betroffen.join(', ')}');
    });
  });
}
