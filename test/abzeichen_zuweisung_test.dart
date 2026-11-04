import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geomania/data/abzeichen_data.dart';
import 'package:geomania/services/abzeichen_service.dart';
import 'package:geomania/services/abzeichen_zuweisung_service.dart';
import 'package:geomania/services/spielstand.dart';

// ── Gezielte Abzeichen-Verleihung ────────────────────────────────────────────
//
// Was hier NICHT geprüft werden kann: der Firestore-Abruf. Die Verleihung
// hängt an einer uid, die es im Test nicht gibt — pruefeBeimStart() steigt
// deshalb sofort aus, und zwar genau so, wie sie es soll.
//
// Geprüft wird das Drumherum, und das ist der Teil mit den Fallen:
//
//   - Der Popup-Zustand überlebt einen Programmstart. Wer die App zwischen
//     Verleihung und Ankunft auf dem Home-Screen schliesst, soll das Popup
//     beim nächsten Mal bekommen, statt dass die Münze still im Album liegt.
//   - Die Verleihung ist idempotent — die Mechanik darf beliebig oft laufen.
//   - Die Merker sind als GERÄTE-Schlüssel eingeordnet und wandern nicht in
//     die Cloud (sonst überspränge ein zweites Gerät die Prüfung).
//   - Es gibt KEIN Schreibrecht auf die Sammlung: Sonst könnte sich jeder
//     selbst Abzeichen eintragen.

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
  TestWidgetsFlutterBinding.ensureInitialized();

  final dienst =
      File('lib/services/abzeichen_zuweisung_service.dart').readAsStringSync();
  final regeln = File('firestore.rules').readAsStringSync();
  final home = File('lib/screens/home_screen.dart').readAsStringSync();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Ohne Anmeldung passiert nichts', () {
    test('pruefeBeimStart steigt still aus', () async {
      // Keine uid im Test -> kein Firestore-Zugriff, keine Ausnahme.
      await AbzeichenZuweisungService.pruefeBeimStart();
      expect(await AbzeichenZuweisungService.offeneAbzeichen(), isEmpty);
      expect(await AbzeichenService.getFreigeschaltete(), isEmpty);
    });
  });

  group('Der Popup-Zustand liegt in den Einstellungen', () {
    test('ein offenes Popup überlebt den Programmstart', () async {
      // Nachgebaut, was pruefeBeimStart() nach einer erfolgreichen Verleihung
      // hinterlässt — den Zugriff darauf hat der Dienst, nicht der Test.
      SharedPreferences.setMockInitialValues({
        'abzeichen_zuweisung_popup_offen': ['urgestein'],
      });
      final offen = await AbzeichenZuweisungService.offeneAbzeichen();
      expect(offen.map((a) => a.id), ['urgestein']);
    });

    test('erst nach popupsErledigt ist es weg', () async {
      SharedPreferences.setMockInitialValues({
        'abzeichen_zuweisung_popup_offen': ['urgestein'],
      });
      expect(await AbzeichenZuweisungService.offeneAbzeichen(), isNotEmpty);
      await AbzeichenZuweisungService.popupsErledigt();
      expect(await AbzeichenZuweisungService.offeneAbzeichen(), isEmpty);
    });

    test('unbekannte IDs tauchen nicht im Album auf', () async {
      // Ein Tippfehler in der Firebase-Konsole darf nicht zu einer Münze
      // führen, die es nicht gibt.
      SharedPreferences.setMockInitialValues({
        'abzeichen_zuweisung_popup_offen': ['gibt_es_nicht', 'urgestein'],
      });
      final offen = await AbzeichenZuweisungService.offeneAbzeichen();
      expect(offen.map((a) => a.id), ['urgestein']);
    });

    test('mehrere Abzeichen kommen in Album-Reihenfolge', () async {
      // Sonst erschienen sie willkürlich durcheinander. Genommen werden die
      // ersten drei des Albums, absichtlich in verdrehter Reihenfolge
      // eingetragen.
      final ids = alleAbzeichen.take(3).map((a) => a.id).toList();
      SharedPreferences.setMockInitialValues({
        'abzeichen_zuweisung_popup_offen': ids.reversed.toList(),
      });
      final offen = await AbzeichenZuweisungService.offeneAbzeichen();
      expect(offen.map((a) => a.id), ids);
    });

    test('debugZuruecksetzen räumt beide Merker ab', () async {
      SharedPreferences.setMockInitialValues({
        'abzeichen_zuweisung_erledigt': ['uid1:urgestein'],
        'abzeichen_zuweisung_popup_offen': ['urgestein'],
      });
      await AbzeichenZuweisungService.debugZuruecksetzen();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('abzeichen_zuweisung_erledigt'), isNull);
      expect(prefs.getStringList('abzeichen_zuweisung_popup_offen'), isNull);
    });
  });

  group('Verleihen ist idempotent', () {
    test('zweimal dasselbe Abzeichen gibt nur einmal true', () async {
      // Darauf beruht die ganze Verträglichkeit: Die Mechanik darf auf jedem
      // Gerät und bei jedem Start laufen, ohne doppelt zu feiern.
      expect(await AbzeichenService.verleihen('urgestein'), isTrue);
      expect(await AbzeichenService.verleihen('urgestein'), isFalse);
      expect(await AbzeichenService.getFreigeschaltete(), {'urgestein'});
    });
  });

  group('Verträglichkeit mit der Cloud-Sicherung', () {
    test('die Merker sind als Geräte-Schlüssel eingeordnet', () {
      // Es sind Notizen darüber, was DIESES Gerät noch zu zeigen hat — nicht
      // Teil des Spielstands.
      for (final schluessel in [
        'abzeichen_zuweisung_erledigt',
        'abzeichen_zuweisung_popup_offen',
      ]) {
        expect(nurGeraetPraefixe, contains(schluessel));
        expect(syncPraefixe.any((p) => schluessel.startsWith(p)), isFalse,
            reason: '$schluessel darf nicht in die Cloud wandern');
      }
    });

    test('das Abzeichen selbst wandert als Vereinigungs-Liste mit', () {
      // Deshalb braucht die Zuweisung keine eigene Synchronisierung: Die
      // Münze erreicht die anderen Geräte über diesen Schlüssel.
      expect(kVereinigungPraefixe, contains('abzeichen_freigeschaltet'));
    });

    test('verliehen wird über den bestehenden Weg', () {
      expect(dienst, contains('AbzeichenService.verleihen(id)'));
    });
  });

  group('Niemand kann sich selbst Abzeichen eintragen', () {
    test('die Regel erlaubt nur Lesen, und nur dem Betroffenen', () {
      final abschnitt = regelBlock(regeln, 'abzeichen_zuweisungen');
      expect(abschnitt, isNotEmpty, reason: 'Regelblock nicht gefunden');
      expect(
          abschnitt,
          contains(
              'allow read: if request.auth != null && request.auth.uid == uid;'));
      expect(abschnitt, contains('allow write: if false;'));
    });

    test('die Sammlung liegt NICHT unter spieler/{uid}', () {
      // Dort hat der Besitzer Schreibrecht auf alles darunter — eine
      // Zuweisung wäre dann ein Formular.
      expect(dienst, contains("static const sammlung = 'abzeichen_zuweisungen'"));
      expect(dienst, isNot(contains("'spieler'")));
    });
  });

  group('Das Popup kollidiert nicht mit dem Urgestein', () {
    test('beide laufen nacheinander, nicht übereinander', () {
      // AbzeichenPopup.zeigen awaitet bis zum Wegtippen; die Reihenfolge
      // ergibt sich daraus von selbst, solange beide Aufrufe awaited sind.
      expect(home, contains('Future<void> _zeigeEhrungen() async {\n'
          '    await _zeigeUrgestein();\n'
          '    await _zeigeZugewieseneAbzeichen();\n'
          '  }'));
      expect(home, contains('addPostFrameCallback((_) => _zeigeEhrungen())'));
    });

    test('jeder trägt seinen eigenen Merker', () {
      expect(dienst, contains("'abzeichen_zuweisung_popup_offen'"));
      expect(dienst, isNot(contains('urgestein_popup_offen')));
    });
  });
}
