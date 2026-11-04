import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/l10n/uebersetzungen_update.dart';
import 'package:geomania/screens/update_erzwungen_screen.dart';

// ── Das erzwungene Update ────────────────────────────────────────────────────
//
// Was hier NICHT geprüft werden kann: der Firestore-Abruf selbst. Dafür
// bräuchte es eine laufende Datenbank oder eine nachgebaute — und das Risiko
// liegt nicht im Abruf, sondern in den Entscheidungen darum herum. Genau die
// sind prüfbar:
//
//   - Die Sperre lässt sich nicht wegklicken (PopScope, und sie ist das home
//     der App, keine Route darüber).
//   - Jeder Fehlerfall lässt REIN. Das ist die wichtigste Zusage des ganzen
//     Blocks: Eine Sperre, die aus Versehen zuschlägt, lässt sich nicht von
//     aussen wieder öffnen, weil die App dann nicht mehr benutzbar ist. Im
//     Quelltext nachgewiesen, weil jeder dieser Wege eine Plattform braucht.
//   - Die Schwelle steht serverseitig und ist nirgends im Code eingebaut.
//   - Der Screen trägt alle Texte auf Englisch — er ist der einzige, den
//     jemand zu sehen bekommt, wenn sonst nichts mehr geht.
//
// Die Vollbild-Sperre selbst wird ECHT gepumpt: Sie hat keine Abhängigkeit,
// die eine Plattform braucht, solange niemand auf den Knopf tippt.

/// Der Regelblock einer Sammlung, von `match /<name>/` bis zur
/// schliessenden Klammer auf derselben Ebene.
///
/// Nicht "von hier bis zur nächsten Sammlung": Dann hinge jeder Test an der
/// Reihenfolge der Blöcke in firestore.rules, und das Einfügen einer weiteren
/// Regel dazwischen würde ihn umwerfen.
String regelBlock(String regeln, String sammlung) {
  final zeilen = regeln.split('\n');
  final start = zeilen.indexWhere((z) => z.contains('match /$sammlung/'));
  if (start < 0) return '';
  final ende = zeilen.indexWhere((z) => z.trimRight() == '    }', start);
  if (ende < 0) return '';
  return zeilen.sublist(start, ende + 1).join('\n');
}

void main() {
  final dienst =
      File('lib/services/update_zwang_service.dart').readAsStringSync();
  final mainDart = File('lib/main.dart').readAsStringSync();
  final regeln = File('firestore.rules').readAsStringSync();

  group('Im Zweifel reinlassen', () {
    test('jeder Fehlerweg endet bei false', () {
      // mussAktualisieren() hat genau vier Ausgänge: kein Web, keine lesbare
      // Buildnummer, keine Schwelle, und der try/catch um alles.
      expect(dienst, contains('if (kIsWeb) return false;'));
      expect(dienst, contains('if (build == null) return false;'));
      expect(dienst, contains('if (schwelle == null) return false;'));
      expect(
          dienst,
          contains("debugPrint('[Update] Prüfung fehlgeschlagen, wird "
              "reingelassen: \$e');"),
          reason: 'der catch-Zweig muss reinlassen, nicht sperren');
      // Nirgends ein `return true` ausser dem Vergleich selbst.
      final trueRueckgaben =
          RegExp(r'return true;').allMatches(dienst).length;
      expect(trueRueckgaben, 0,
          reason: 'gesperrt wird ausschliesslich über den Vergleich '
              'build < schwelle, nie über ein festes true');
    });

    test('der Abruf ist zeitlich gedeckelt', () {
      // Die Prüfung sitzt im Startablauf. Ein hängender Abruf wäre sonst ein
      // hängender Start — und zwar für alle.
      expect(dienst, contains('.timeout(zeitfenster)'));
      expect(dienst, contains('static const zeitfenster = Duration('));
    });

    test('_schwelle fängt selbst und gibt null zurück', () {
      final abschnitt = dienst.substring(dienst.indexOf('_schwelle() async'));
      expect(abschnitt, contains('} catch (e) {'));
      expect(abschnitt.split('} catch (e) {')[1], contains('return null;'));
    });
  });

  group('Die Schwelle steht serverseitig', () {
    test('keine Mindest-Buildnummer im Code', () {
      // Eine im Code eingebaute Schwelle wäre genau das, was dieser Block
      // vermeiden soll: Sie zu ändern bräuchte einen neuen Build.
      expect(dienst, contains("static const sammlung = 'app_konfiguration'"));
      expect(dienst, contains("static const dokument = 'update'"));
      expect(dienst, contains("d['minBuildAndroid']"));
      expect(dienst, contains("d['minBuildIos']"));
    });

    test('eine als Text eingetippte Zahl wird mitgelesen', () {
      // Der wahrscheinlichste Tippfehler in der Firebase-Konsole: 31 als
      // String statt als Number. Dann soll die Schwelle greifen und nicht
      // stillschweigend ignoriert werden.
      expect(dienst, contains('int.tryParse(s.trim())'));
    });

    test('Android- und iOS-Schwelle sind getrennt', () {
      // Store-Prüfungen dauern unterschiedlich lang; eine gemeinsame
      // Schwelle würde die eine Plattform aussperren, während die neue
      // Fassung dort noch in der Prüfung liegt.
      expect(dienst, contains('Platform.isAndroid ? minBuildAndroid : minBuildIos'));
    });
  });

  group('Kein Weg an der Sperre vorbei', () {
    test('die Sperre steht VOR der Anmeldung', () {
      // Eine Sperre, die erst nach dem Login greift, wäre für jeden
      // wirkungslos, der gar nicht angemeldet ist.
      //
      // Gesucht wird INNERHALB von build(): istAngemeldetFuerApp kommt
      // vorher schon in _pruefeName() vor, und ein indexOf über die ganze
      // Datei fände diese Stelle — der Test wäre dann immer rot.
      final build = mainDart.substring(
          mainDart.indexOf('    // Reihenfolge beim allerersten Start:'));
      final sperre = build.indexOf('if (_updateNoetig == true)');
      final anmeldung = build.indexOf('if (!AuthService.istAngemeldetFuerApp)');
      expect(sperre, greaterThanOrEqualTo(0));
      expect(anmeldung, greaterThan(0));
      expect(sperre, lessThan(anmeldung));
    });

    test('es wird auf die Prüfung gewartet, nicht nachgeschoben', () {
      // Sonst könnte der Spieler in der Zwischenzeit eine Station öffnen, und
      // die Sperre erschiene UNTER der gepushten Route.
      expect(mainDart, contains('if (_updateNoetig == null) return _wartenAnsicht();'));
    });

    testWidgets('PopScope lässt nicht zurück', (tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: UpdateErzwungenScreen()));
      await tester.pumpAndSettle();
      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);
    });

    testWidgets('Überschrift und Knopf stehen da', (tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: UpdateErzwungenScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Bitte aktualisiere GeoMania'), findsOneWidget);
      expect(find.text('Jetzt aktualisieren'), findsOneWidget);
    });

    testWidgets('kein Überlauf auf kleinem Schirm und bei grosser Schrift',
        (tester) async {
      // Der Screen ist eine Sackgasse: Läuft hier etwas über, kommt der
      // Spieler nicht an den Knopf und damit nicht weiter.
      for (final (groesse, skala) in [
        (const Size(320, 568), 1.0), // kleinstes noch unterstütztes Gerät
        (const Size(320, 568), 1.5),
        (const Size(412, 915), 1.5),
        (const Size(768, 1024), 1.0),
      ]) {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = groesse;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MediaQuery(
          data: MediaQueryData(
            size: groesse,
            textScaler: TextScaler.linear(skala),
            padding: const EdgeInsets.only(bottom: 48),
          ),
          child: const MaterialApp(home: UpdateErzwungenScreen()),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'Überlauf bei $groesse, Skala $skala');
        // Der Knopf muss über der System-Navigation bleiben.
        final unterkante =
            tester.getBottomLeft(find.text('Jetzt aktualisieren')).dy;
        expect(unterkante, lessThanOrEqualTo(groesse.height - 48),
            reason: 'Knopf unter der System-Navigation bei $groesse');
      }
    });
  });

  group('Firestore-Regeln', () {
    test('die Schwelle ist öffentlich lesbar und von niemandem schreibbar',
        () {
      final abschnitt = regelBlock(regeln, 'app_konfiguration');
      expect(abschnitt, isNotEmpty, reason: 'Regelblock nicht gefunden');
      expect(abschnitt, contains('allow read: if true;'));
      expect(abschnitt, contains('allow write: if false;'));
    });
  });

  group('Englische Fassung', () {
    test('jeder Text des Screens ist übersetzt', () {
      final screen =
          File('lib/screens/update_erzwungen_screen.dart').readAsStringSync();
      // Die vier t()-Aufrufe des Screens, zusammengesetzt aus benachbarten
      // Literalen — hier genügt der Abgleich der Anzahl plus der Schlüssel
      // selbst.
      expect(RegExp(r"\bt\(").allMatches(screen).length, 4);
      expect(uebersetzungenUpdate.length, 4);
      for (final e in uebersetzungenUpdate.entries) {
        expect(e.value, isNotEmpty);
        expect(e.value, isNot(e.key),
            reason: '"${e.key}" ist nicht übersetzt, nur kopiert');
      }
    });
  });
}
