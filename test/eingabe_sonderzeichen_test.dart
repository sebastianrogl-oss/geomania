import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/alle_laender.dart';
import 'package:geomania/data/countries.dart';
import 'package:geomania/data/laender_aliase.dart';
import 'package:geomania/l10n/hauptstaedte_en.dart';
import 'package:geomania/l10n/laendernamen_en.dart';
import 'package:geomania/services/eingabe_vergleich.dart';

// ── Sonderzeichen in den Eingabe-Modi ────────────────────────────────────────
//
// Die Antworten stehen im Datensatz in korrekter Schreibweise und werden so
// auch als Lösung angezeigt. Beim VERGLEICH wird normalisiert — diakritische
// Zeichen auf ihren Grundbuchstaben, dazu die Fälle, die eine
// Unicode-Zerlegung nicht abdeckt (ß, ø, ł, æ, đ), und Trenn- wie
// Leerzeichen ganz weg.
//
// Die wichtigsten zwei Tests stehen weiter unten und prüfen nicht einzelne
// Beispiele, sondern den GANZEN Datensatz:
//
//   - "jedes Zeichen ... ist abgedeckt": Ein Zeichen, das die Tabelle nicht
//     kennt, bleibt stehen (statt still verschluckt zu werden) und fällt hier
//     auf. Das ist die Zusage, die eine echte NFD-Normalisierung geben würde
//     — nur nachprüfbar.
//   - "keine zwei Antworten fallen zusammen": Der Vergleich ist großzügig,
//     und Großzügigkeit kann zwei verschiedene Antworten gleich machen. Ein
//     neues Land darf das nicht unbemerkt kippen.

/// Alle Zeichenketten, die in einem Eingabe-Modus als richtige Antwort
/// vorkommen können.
///
/// Welche es sind, steht in station_session_service.dart: Die
/// Hauptstadt-Eingabe nimmt `co.capital`, Flaggen- und Umriss-Eingabe
/// `co.name` — beides lokalisierte Getter, also zählen die deutsche UND die
/// englische Fassung. `landByIso[...].name` aus alle_laender.dart ist der
/// Ausweichwert, wenn ein Land nicht in countries.dart steht.
Map<String, List<String>> _antwortenNachGruppe() => {
      'Ländername DE': countries.map((c) => c.nameDe).toList(),
      'Hauptstadt DE': countries.map((c) => c.capitalDe).toList(),
      'Ländername EN': laendernamenEn.values.toList(),
      'Hauptstadt EN': hauptstaedteEn.values.toList(),
      'alle_laender': alleLaender.map((l) => l.name).toList(),
    };

Country _land(String iso2) => countries.firstWhere((c) => c.iso2 == iso2);

void main() {
  group('Diakritika fallen in beide Richtungen', () {
    test('Reykjavik und Reykjavík gelten beide', () {
      // Der Fall aus dem Auftrag — hier gegen die Funktion geprüft und nicht
      // gegen den Datensatz: Island steht dort als "Reykjavik", OHNE das í
      // (siehe den Hinweis im Test "der Datensatz ist unangetastet" weiter
      // unten). Der Vergleich muss beide Richtungen tragen, egal welche
      // Schreibweise im Datensatz landet.
      expect(eingabeStimmt('Reykjavik', 'Reykjavík'), isTrue);
      expect(eingabeStimmt('Reykjavík', 'Reykjavík'), isTrue);
      // Und andersherum — wer das Zeichen tippt, obwohl die Antwort keines
      // hat, soll auch recht haben.
      expect(eingabeStimmt('Reykjavík', 'Reykjavik'), isTrue);
    });

    test('ein Beispiel je Sonderzeichen des echten Datensatzes', () {
      // Die dreizehn Zeichen, die im Datensatz tatsächlich vorkommen, jeweils
      // mit der Eingabe, die ein Spieler ohne diese Taste tippen würde.
      const faelle = {
        'á': ('Bogota', 'Bogotá'), // CO
        'ã': ('Sao Tome', 'São Tomé'), // ST
        'ä': ('Danemark', 'Dänemark'), // DK
        'é': ('San Jose', 'San José'), // CR
        'í': ('Brasilia', 'Brasília'), // BR
        'ó': ('Asuncion', 'Asunción'), // PY
        'ö': ('Pjongjang', 'Pjöngjang'), // KP
        'ü': ('Brussel', 'Brüssel'), // BE
        'ă': ('Chisinau', 'Chișinău'), // MD — fiel vorher durch
        'ș': ('Chisinau', 'Chișinău'), // MD — fiel vorher durch
        'ʻ': ('Nukualofa', 'Nukuʻalofa'), // TO — fiel vorher durch
        'Ä': ('Agypten', 'Ägypten'), // EG (Großbuchstabe)
        'Ö': ('Osterreich', 'Österreich'), // AT (Großbuchstabe)
      };
      faelle.forEach((zeichen, fall) {
        final (eingabe, antwort) = fall;
        expect(eingabeStimmt(eingabe, antwort), isTrue,
            reason: '$zeichen: "$eingabe" muss "$antwort" treffen');
      });
    });

    test('deutsche Umlaute gelten in BEIDEN Tippweisen', () {
      // Der Fehler der Vorgängerfassung: Sie bildete ü fest auf "ue" ab,
      // "Brussel" wurde dadurch abgelehnt. Beides muss gehen.
      for (final eingabe in ['Brussel', 'Bruessel', 'Brüssel', 'brüssel']) {
        expect(eingabeStimmt(eingabe, 'Brüssel'), isTrue, reason: eingabe);
      }
      for (final eingabe in ['Osterreich', 'Oesterreich', 'Österreich']) {
        expect(eingabeStimmt(eingabe, 'Österreich'), isTrue, reason: eingabe);
      }
      for (final eingabe in ['Sudafrika', 'Suedafrika', 'Südafrika']) {
        expect(eingabeStimmt(eingabe, 'Südafrika'), isTrue, reason: eingabe);
      }
      // ß gibt es nur in einer sinnvollen Umschrift.
      expect(eingabeStimmt('Grossbritannien', 'Großbritannien'), isTrue);
    });

    test('zerlegte Eingabe (NFD) trifft genauso', () {
      // macOS und iOS liefern Text oft zerlegt: "í" kommt als "i" + U+0301
      // an. Für den Spieler ist das unsichtbar, für einen Vergleich auf
      // Zeichenketten nicht.
      const zerlegt = 'Brasi\u0301lia'; // i + combining acute
      expect(zerlegt, isNot('Brasília'));
      expect(eingabeStimmt(zerlegt, 'Brasília'), isTrue);
    });
  });

  group('Trenn- und Leerzeichen', () {
    test('Punkte', () {
      expect(eingabeStimmt('Washington DC', 'Washington D.C.'), isTrue);
      expect(eingabeStimmt('Washington D.C.', 'Washington D.C.'), isTrue);
      expect(eingabeStimmt('St Lucia', 'St. Lucia'), isTrue);
    });

    test('Bindestriche und Leerzeichen', () {
      expect(eingabeStimmt('Mexiko Stadt', 'Mexiko-Stadt'), isTrue);
      expect(eingabeStimmt('mexikostadt', 'Mexiko-Stadt'), isTrue);
      expect(eingabeStimmt('Port au Prince', 'Port-au-Prince'), isTrue);
      expect(eingabeStimmt('  Neu   Delhi  ', 'Neu-Delhi'), isTrue);
    });

    test('Apostrophe in jeder Schreibweise', () {
      expect(eingabeStimmt("Cote d'Ivoire", "Côte d'Ivoire"), isTrue);
      expect(eingabeStimmt('Cote d Ivoire', "Côte d'Ivoire"), isTrue);
      expect(eingabeStimmt('Cote d’Ivoire', "Côte d'Ivoire"), isTrue);
      expect(eingabeStimmt("N'Djamena", "N'Djamena"), isTrue);
      expect(eingabeStimmt('NDjamena', "N'Djamena"), isTrue);
    });

    test('Groß- und Kleinschreibung ist gleichgültig', () {
      expect(eingabeStimmt('DEUTSCHLAND', 'Deutschland'), isTrue);
      expect(eingabeStimmt('deutschland', 'Deutschland'), isTrue);
    });
  });

  group('Gegenprobe: falsch bleibt falsch', () {
    test('ein anderes Land zählt nicht', () {
      expect(eingabeStimmt('Berlin', 'Brüssel'), isFalse);
      expect(eingabeStimmt('Österreich', 'Australien'), isFalse);
      expect(eingabeStimmt('Chisinau', 'Bukarest'), isFalse);
      expect(eingabeStimmt('Sao Paulo', 'São Tomé'), isFalse);
    });

    test('ein Buchstabe daneben zählt nicht', () {
      // Normalisiert wird, nicht geraten: Tippfehler bleiben Tippfehler.
      expect(eingabeStimmt('Brusel', 'Brüssel'), isFalse);
      expect(eingabeStimmt('Reykjavk', 'Reykjavík'), isFalse);
      expect(eingabeStimmt('Bogot', 'Bogotá'), isFalse);
    });

    test('eine leere Eingabe zählt nie', () {
      expect(eingabeStimmt('', 'Brüssel'), isFalse);
      expect(eingabeStimmt('   ', 'Brüssel'), isFalse);
      // Auch nicht gegen eine leere Antwort — sonst wäre "nichts" richtig,
      // sobald irgendwo ein Wert fehlt.
      expect(eingabeStimmt('', ''), isFalse);
      expect(eingabeStimmt('-. ', ''), isFalse);
    });
  });

  group('Die Lösung behält ihr Sonderzeichen', () {
    test('der Datensatz ist unangetastet', () {
      // Die Normalisierung passiert AUSSCHLIESSLICH im Vergleich. Was
      // angezeigt wird, ist der Datensatzwert — diese Prüfung schlägt an,
      // wenn jemand die Daten "aufräumt".
      // ISLAND FEHLT SEIN AKZENT: Der Datensatz sagt "Reykjavik", die
      // korrekte isländische (und nach Duden auch deutsche) Schreibweise ist
      // "Reykjavík". Hier bewusst so festgehalten, wie es IST, nicht wie es
      // sein sollte — die Daten zu ändern war ausdrücklich nicht Teil dieser
      // Änderung. Wird das Zeichen später nachgetragen, schlägt diese Zeile
      // an und ist dann die Erinnerung, dass es Absicht war.
      expect(_land('IS').capitalDe, 'Reykjavik');
      expect(_land('MD').capitalDe, 'Chișinău');
      expect(_land('CO').capitalDe, 'Bogotá');
      expect(_land('BE').capitalDe, 'Brüssel');
      expect(_land('TO').capitalDe, 'Nukuʻalofa');
      expect(_land('AT').nameDe, 'Österreich');
      expect(_land('ST').nameDe, 'São Tomé und Príncipe');
      expect(laendernamenEn['ST'], 'São Tomé and Príncipe');
    });

    test('normalisiereEingabe verändert die Antwort nicht in-place', () {
      // Trivial, aber die Zusage, auf der alles beruht: Die Funktion gibt
      // eine neue Zeichenkette zurück und lässt die Vorlage stehen.
      const original = 'Chișinău';
      expect(normalisiereEingabe(original), 'chisinau');
      expect(original, 'Chișinău');
    });
  });

  group('Der ganze Datensatz', () {
    test('jedes Zeichen jeder Antwort ist abgedeckt', () {
      // Die Zusage, die eine echte NFD-Normalisierung geben würde — hier
      // nachprüfbar: Was die Tabelle nicht kennt, bleibt stehen und
      // erscheint in ungedeckteZeichen().
      final offen = <String, Set<String>>{};
      _antwortenNachGruppe().forEach((gruppe, antworten) {
        for (final a in antworten) {
          final luecken = ungedeckteZeichen(a);
          if (luecken.isNotEmpty) {
            offen.putIfAbsent('$gruppe: "$a"', () => {}).addAll(luecken);
          }
        }
      });
      expect(offen, isEmpty,
          reason: 'Zeichen ohne Eintrag in _grundbuchstabe:\n'
              '${offen.entries.map((e) => '  ${e.key} -> ${e.value}').join('\n')}');
    });

    test('auch die Aliase sind abgedeckt', () {
      for (final e in laenderAliase.entries) {
        for (final alias in e.value) {
          expect(ungedeckteZeichen(alias), isEmpty, reason: '${e.key}: $alias');
        }
      }
    });

    test('keine zwei Antworten derselben Gruppe fallen zusammen', () {
      // Der Vergleich ist großzügig (Leerzeichen und Punkte fallen weg) —
      // damit könnten zwei verschiedene Antworten gleich werden. Heute tut
      // das keine einzige; dieser Test hält es fest, damit ein neues Land es
      // nicht unbemerkt kippt.
      _antwortenNachGruppe().forEach((gruppe, antworten) {
        final nachForm = <String, Set<String>>{};
        for (final a in antworten) {
          for (final f in eingabeFormen(a)) {
            nachForm.putIfAbsent(f, () => {}).add(a);
          }
        }
        final kollisionen =
            nachForm.entries.where((e) => e.value.length > 1).toList();
        expect(kollisionen, isEmpty,
            reason: '$gruppe — verschiedene Antworten mit gleicher Form:\n'
                '${kollisionen.map((e) => '  "${e.key}" <- ${e.value.join(" | ")}').join('\n')}');
      });
    });

    test('kein Alias trifft ein fremdes Land', () {
      // Ein Alias ist eine zusätzliche richtige Antwort für EIN Land. Würde
      // er nach der Normalisierung auf den Namen eines anderen passen, wäre
      // dort eine falsche Antwort richtig.
      final namenFormen = <String, Set<String>>{};
      for (final c in countries) {
        for (final name in [c.nameDe, laendernamenEn[c.iso2] ?? c.nameDe]) {
          for (final f in eingabeFormen(name)) {
            namenFormen.putIfAbsent(f, () => {}).add(c.iso2);
          }
        }
      }
      for (final e in laenderAliase.entries) {
        for (final alias in e.value) {
          for (final f in eingabeFormen(alias)) {
            final treffer = namenFormen[f] ?? const <String>{};
            expect(treffer.where((i) => i != e.key), isEmpty,
                reason: 'Alias "$alias" (${e.key}) trifft auch '
                    '${treffer.where((i) => i != e.key).join(", ")}');
          }
        }
      }
    });

    test('jeder Alias trifft sein eigenes Land wirklich', () {
      // Die Aliase mussten früher vornormalisiert im Datensatz stehen. Jetzt
      // gehen sie durch dieselbe Normalisierung wie alles andere — geprüft
      // wird deshalb nicht mehr ihre Schreibweise, sondern dass sie
      // funktionieren.
      for (final e in laenderAliase.entries) {
        final co = countries.where((c) => c.iso2 == e.key).firstOrNull;
        if (co == null) continue;
        for (final alias in e.value) {
          expect(eingabeStimmt(alias, co.nameDe, aliase: e.value), isTrue,
              reason: '${e.key}: "$alias"');
        }
      }
    });
  });

  group('Normalisierung ist in sich stimmig', () {
    test('idempotent — zweimal angewandt ändert nichts', () {
      for (final s in [
        'Chișinău', 'Brüssel', "Côte d'Ivoire", 'Washington D.C.',
        'São Tomé und Príncipe', 'Nukuʻalofa', 'Großbritannien',
      ]) {
        final einmal = normalisiereEingabe(s);
        expect(normalisiereEingabe(einmal), einmal, reason: s);
      }
    });

    test('ohne Sonderzeichen gibt es nur eine Form', () {
      expect(eingabeFormen('Berlin'), {'berlin'});
      expect(eingabeFormen('Brasília'), {'brasilia'});
    });

    test('mit deutschem Umlaut gibt es zwei', () {
      expect(eingabeFormen('Brüssel'), {'brussel', 'bruessel'});
      expect(eingabeFormen('Pjöngjang'), {'pjongjang', 'pjoengjang'});
    });

    test('der Vergleich ist symmetrisch', () {
      for (final (a, b) in [
        ('Brussel', 'Brüssel'),
        ('Chisinau', 'Chișinău'),
        ('Washington DC', 'Washington D.C.'),
        ('Sao Tome', 'São Tomé'),
      ]) {
        expect(eingabeStimmt(a, b), isTrue, reason: '$a -> $b');
        expect(eingabeStimmt(b, a), isTrue, reason: '$b -> $a');
      }
    });
  });
}
