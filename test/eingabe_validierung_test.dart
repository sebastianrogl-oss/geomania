import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/countries.dart';
import 'package:geomania/data/laender_aliase.dart';
import 'package:geomania/services/eingabe_vergleich.dart';

// normalisiereEingabe lag bis zuletzt in station_quiz_screen.dart. Sie ist
// nach lib/services/eingabe_vergleich.dart gewandert, als der Vergleich
// tabellengetrieben wurde — die Begründung steht dort. Die Sonderzeichen
// selbst prüft test/eingabe_sonderzeichen_test.dart.

void main() {
  test('normalisiereEingabe ist case-insensitive', () {
    expect(normalisiereEingabe('Deutschland'), normalisiereEingabe('deutschland'));
    expect(normalisiereEingabe('DEUTSCHLAND'), normalisiereEingabe('deutschland'));
  });

  test('Umlaute/Akzente werden toleriert — in beiden Tippweisen', () {
    // normalisiereEingabe liefert EINE Fassung (Grundbuchstabe); für den
    // Vergleich zählt die Menge aus beiden, siehe eingabeStimmt. "Suedafrika"
    // und "Sudafrika" müssen deshalb beide gehen — die Vorgängerfassung
    // bildete ü fest auf "ue" ab und lehnte "Sudafrika" ab.
    expect(eingabeStimmt('Suedafrika', 'Südafrika'), isTrue);
    expect(eingabeStimmt('Sudafrika', 'Südafrika'), isTrue);
    expect(eingabeStimmt('Cote d Ivoire', "Côte d'Ivoire"), isTrue);
    expect(eingabeStimmt('Perou', 'Pérou'), isTrue);
  });

  test('überflüssige Leerzeichen sind gleichgültig', () {
    expect(normalisiereEingabe('  Deutschland  '), normalisiereEingabe('Deutschland'));
    expect(eingabeStimmt('Neu   Seeland', 'Neuseeland'), isTrue);
  });

  test('laenderAliase: gängige alternative Schreibweisen sind hinterlegt', () {
    expect(laenderAliase['US'], contains('usa'));
    expect(laenderAliase['GB'], contains('england'));
    expect(laenderAliase['CZ'], contains('tschechei'));
  });

  // Hier stand: "laenderAliase-Werte sind bereits normalisiert" — geprüft
  // über normalisiereEingabe(alias) == alias.
  //
  // Diese Zusage ist mit dem neuen Vergleich GEGENSTANDSLOS, und zwar zu
  // Recht: Die Aliase gehen durch dieselbe Normalisierung wie die Antwort,
  // sie müssen also nicht mehr vornormalisiert im Datensatz stehen. Elf der
  // dreiunddreissig stehen mehrwortig da ("demokratische republik kongo") und
  // würden die alte Prüfung jetzt reissen, obwohl sie tadellos funktionieren.
  //
  // An ihre Stelle tritt die Prüfung, auf die es ankommt: dass jeder Alias
  // seine Antwort wirklich trifft. Das ist stärker — die alte Fassung hätte
  // einen Alias durchgelassen, der zwar normalisiert aussieht, aber zu keinem
  // Land passt.
  test('jeder Alias trifft die Antwort seines Landes', () {
    for (final entry in laenderAliase.entries) {
      final co = countries.where((c) => c.iso2 == entry.key).firstOrNull;
      expect(co, isNotNull,
          reason: '${entry.key}: Alias-Eintrag ohne Land im Datensatz');
      for (final alias in entry.value) {
        expect(eingabeStimmt(alias, co!.nameDe, aliase: entry.value), isTrue,
            reason: '${entry.key}: Alias "$alias" trifft "${co.nameDe}" nicht');
      }
    }
  });
}
