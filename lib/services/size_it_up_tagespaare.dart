/// Die täglichen Länderpaare von Size It Up.
///
/// Alle Spieler bekommen an einem Tag dieselben fünf Paare — gezogen aus dem
/// Datum, wie bei den anderen Tages-Challenges ([TagesSeedService]). Sonst
/// wäre die Tagesrangliste ein Vergleich zwischen verschiedenen Aufgaben.
library;

import 'dart:math';

import '../data/country_rankings.dart';
import '../data/size_it_up_pool.dart';
import 'size_it_up.dart';

/// Runden je Tag.
const int kSizeItUpRunden = 5;

/// Das kleinste erlaubte Flächenverhältnis eines Paars (größeres : kleineres).
///
/// Unter 1,3 sehen zwei Länder auf der Bühne gleich groß aus; die Runde wird
/// zum Münzwurf, ob ×0,9 oder ×1,1 gemeint ist.
const double kPaarVerhaeltnisMin = 1.3;

/// Das größte erlaubte Flächenverhältnis.
///
/// 3,5 und nicht 8, obwohl der Regler bis ×8 reicht — aus zwei Gründen:
///  - Die Bühne zeichnet bis ×4 exakt (kAnzeigeExaktBis); jede Wahrheit muss
///    darin liegen, sonst zeigt die Auflösung eine gedämpfte statt der wahren
///    Größe.
///  - Läge die Wahrheit nahe am Anschlag, verriete schon die Reglerposition
///    die Antwort. Bei 3,5 bleibt nach oben mehr als eine Verdopplung Luft.
const double kPaarVerhaeltnisMax = 3.5;

/// Drei Schwierigkeitsbänder auf dem Verhältnis. Jeder Tag spielt jedes Band
/// mindestens einmal, damit nicht fünf Paare um ×1,5 herum kommen.
const List<(double, double)> kPaarBaender = [
  (1.3, 1.8),
  (1.8, 2.5),
  (2.5, 3.5),
];

/// Darf [a] gegen [b] gespielt werden — von der Form her?
///
/// Nicht gestreckt gegen kompakt (siehe size_it_up_pool.dart).
bool formenVertraeglich(SizeItUpForm a, SizeItUpForm b) =>
    !((a == SizeItUpForm.gestreckt && b == SizeItUpForm.kompakt) ||
        (a == SizeItUpForm.kompakt && b == SizeItUpForm.gestreckt));

/// Die Fläche aus dem Datensatz, oder null.
double? _flaeche(String iso2) {
  for (final c in countryRankings) {
    if (c.iso2 == iso2) return c.area;
  }
  return null;
}

/// Die Pool-Länder, die eine Flächenangabe haben — sortiert, damit die
/// Ziehung nicht von der Reihenfolge einer Map abhängt.
final List<String> _laender = (kSizeItUpPool.keys
        .where((iso) => (_flaeche(iso) ?? 0) > 0)
        .toList()
      ..sort());

/// Wie viele Runden eines Tages aus welchem Band kommen: zwei leichte, zwei
/// mittlere, ein schweres. Die Reihenfolge wird je Tag gemischt.
///
/// Fest und nicht gewürfelt, weil jedes Band seinen eigenen Durchlauf hat
/// (siehe [sizeItUpTagespaare]): Wie weit ein Band an Tag n ist, muss sich
/// aus n allein ausrechnen lassen.
const List<int> _kBandJeRunde = [0, 0, 1, 1, 2];

/// Tag 0 der Durchläufe. Beliebig, aber fest.
final DateTime _kStichtag = DateTime.utc(2026, 1, 1);

/// Die fünf Paare für den Kalendertag [tag] — deterministisch: gleicher Tag,
/// gleiche Paare, für jeden Spieler.
///
/// ══ EIN DURCHLAUF JE BAND, KEIN WÜRFELN JE TAG ═════════════════════════════
///
/// Zuerst zog jeder Tag für sich zufällig. Dabei kamen über ein Jahr 4–5 %
/// der Paare innerhalb eines Monats wieder — bei einigen tausend Paaren je
/// Band und rund sechzig Ziehungen im Monat ist das schlicht der Zufall.
///
/// Jetzt sind alle erlaubten Paare eines Bands EINMAL mit festem Seed
/// gemischt, und die Tage gehen diese Liste der Reihe nach ab: Tag n nimmt
/// die Plätze ab n × (Runden aus diesem Band). Ein Paar kommt erst wieder,
/// wenn sein ganzes Band durch ist — das sind Jahre.
///
/// Trifft ein Paar ein Land, das heute schon dran war, rückt die Auswahl
/// weiter. Das verschiebt den Durchlauf um ein paar Plätze, mehr nicht.
///
/// Jedes Paar ist (A, B): A ist der Bezug, B wird geschätzt. Ob B größer
/// oder kleiner ist, entscheidet der Tag, halb und halb — sonst lernte man
/// schnell, den Regler nur nach rechts zu ziehen.
List<LaenderPaar> sizeItUpTagespaare(DateTime tag) {
  final n = DateTime.utc(tag.year, tag.month, tag.day)
      .difference(_kStichtag)
      .inDays;
  final rng = Random(tag.year * 10000 + tag.month * 100 + tag.day);
  final benutzt = <String>{};
  final paare = <LaenderPaar>[];

  final reihenfolge = List.of(_kBandJeRunde)..shuffle(rng);
  final schonAusBand = <int, int>{};
  for (final band in reihenfolge) {
    final liste = _durchlauf(band);
    final jeTag = _kBandJeRunde.where((b) => b == band).length;
    final platz = n * jeTag + (schonAusBand[band] ?? 0);
    schonAusBand[band] = (schonAusBand[band] ?? 0) + 1;
    // Trifft der Platz ein heute schon benutztes Land, wird WEIT gesprungen,
    // nicht zum Nachbarplatz gerückt: Der Nachbarplatz gehört morgen einem
    // anderen Tag, und der zöge dann dasselbe Paar ein zweites Mal. Ein
    // Sprung um ein Siebtel der Liste landet bei einem Paar, das erst in
    // Jahren dran wäre.
    final sprung = liste.length ~/ 7 + 1;
    for (var i = 0; i < liste.length; i++) {
      final (klein, gross) = liste[(platz + i * sprung) % liste.length];
      if (benutzt.contains(klein) || benutzt.contains(gross)) continue;
      benutzt..add(klein)..add(gross);
      paare.add(rng.nextBool() ? (klein, gross) : (gross, klein));
      break;
    }
  }
  return paare;
}

/// Alle erlaubten Paare eines Bands als (kleineres, größeres), einmal mit
/// festem Seed gemischt — der Durchlauf, den die Tage abgehen.
final Map<int, List<LaenderPaar>> _durchlaufCache = {};

List<LaenderPaar> _durchlauf(int band) => _durchlaufCache.putIfAbsent(band, () {
      final (von, bis) = kPaarBaender[band];
      final paare = <LaenderPaar>[];
      for (final a in _laender) {
        for (final b in _laender) {
          if (a == b) continue;
          final faktor = _flaeche(b)! / _flaeche(a)!;
          if (faktor < von || faktor >= bis) continue;
          if (!formenVertraeglich(kSizeItUpPool[a]!, kSizeItUpPool[b]!)) {
            continue;
          }
          paare.add((a, b));
        }
      }
      // Fester Seed je Band: Die Reihenfolge darf sich nie ändern, sonst
      // spielten zwei App-Versionen am selben Tag verschiedene Paare.
      return paare..shuffle(Random(4711 + band));
    });

/// Das wahre Flächenverhältnis B:A eines Paars.
double paarVerhaeltnis(LaenderPaar p) {
  final a = _flaeche(p.$1) ?? 0, b = _flaeche(p.$2) ?? 0;
  if (a <= 0 || b <= 0) return 1;
  return b / a;
}
