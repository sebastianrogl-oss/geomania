import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geomania/data/lernpfad_data.dart';
import 'package:geomania/screens/station_quiz_screen.dart';
import 'package:geomania/theme/systemrand.dart';

// Der Weiter-Knopf lag auf manchen Android-Geräten teilweise unter der
// System-Navigation. Flutter zeichnet dort randlos — die App liegt UNTER dem
// Gestenbalken bzw. der 3-Knopf-Leiste —, und der Knopf im Lernpfad-Quiz hielt
// mit festen 16 Pixeln Abstand zum Rand des FENSTERS, nicht zum sichtbaren
// Bereich.
//
// Am Gerät kann ich das nicht nachstellen, hier schon: die beiden
// Navigationsarten unterscheiden sich nur in der Höhe des Randes, und der
// kommt in beiden Fällen als MediaQuery.padding.bottom an. Die Tests setzen
// diesen Wert und messen, wo der Knopf tatsächlich landet.
//
//   Gestennavigation : rund 16 bis 24 Pixel (je nach Gerät)
//   3-Knopf-Leiste   : rund 48 Pixel
//
// Gemessen wird gegen die UNTERKANTE des sichtbaren Bereichs
// (Bildschirmhöhe minus Rand). Liegt die Unterkante des Knopfes darüber, ist
// er vollständig sichtbar.

const _kBildschirm = Size(412, 915); // typisches Android-Handy

Future<void> _pumpeQuiz(WidgetTester tester, double untenRand) async {
  // Ohne den Merker öffnet der Quiz-Screen beim ersten Vorkommen eines Modus
  // von selbst die Anleitung als Bottom-Sheet — die läge über der Spielfläche
  // und über dem Knopf, den dieser Test messen will.
  SharedPreferences.setMockInitialValues({
    for (final m in LernModus.values) 'onboarding_modus_${m.name}': true,
  });
  // hauptstaedteMultiple und nicht sortierSpiel: Sortierspiel,
  // Preis-Schätzen, Länder-Ranking und Nachbarschafts-Kette tragen ihren
  // Weiter-Knopf SELBST, mitten in der Spielfläche (siehe
  // _hatEigenenWeiterButton). Gemessen werden soll der gemeinsame Knopf am
  // Fuß der Spalte — der, der unter der System-Navigation lag.
  final station = LernStation(
    id: 'test_rand',
    modus: LernModus.hauptstaedteMultiple,
    fragenAnzahl: 3,
    laenderCodes: const ['DE', 'FR', 'IT', 'ES', 'PL', 'SE', 'NO', 'GR'],
    kategorien: const [],
    schwierigkeitsgrad: 2,
  );
  // Pixelverhältnis 1 zuerst, dann die Größe: so sind die gemessenen Werte
  // direkt logische Pixel und mit dem gesetzten Rand vergleichbar.
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = _kBildschirm;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      // viewPadding MIT padding: so sieht ein Fenster aus, dessen unterer
      // Rand von der System-Navigation belegt ist und in dem keine Tastatur
      // offen ist.
      data: MediaQueryData(
        size: _kBildschirm,
        padding: EdgeInsets.only(bottom: untenRand),
        viewPadding: EdgeInsets.only(bottom: untenRand),
      ),
      child: StationQuizScreen(station: station),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('untererRand', () {
    testWidgets('nimmt den System-Rand mit', (tester) async {
      double? gemessen;
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 48)),
        child: Builder(builder: (context) {
          gemessen = untererRand(context, 16);
          return const SizedBox();
        }),
      ));
      expect(gemessen, 64);
    });

    testWidgets('zählt innerhalb einer SafeArea nicht doppelt',
        (tester) async {
      // Wichtig, weil beide Werkzeuge im Code vorkommen: wer untererRand
      // INNERHALB einer SafeArea benutzt, bekommt keinen zweiten Abstand.
      double? gemessen;
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 48)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SafeArea(
            child: Builder(builder: (context) {
              gemessen = untererRand(context, 16);
              return const SizedBox();
            }),
          ),
        ),
      ));
      expect(gemessen, 16);
    });
  });

  group('Lernpfad-Quiz: Weiter-Knopf bleibt im sicheren Bereich', () {
    // 0 ist der Fall ohne System-Navigation (älteres Android ohne randloses
    // Zeichnen, Tablet im Dock): dort darf sich nichts verschoben haben.
    for (final (name, rand) in [
      ('ohne System-Navigation', 0.0),
      ('Gestennavigation, schmal', 16.0),
      ('Gestennavigation, breit', 24.0),
      ('3-Knopf-Navigation', 48.0),
    ]) {
      testWidgets('$name (${rand.toInt()} px)', (tester) async {
        await _pumpeQuiz(tester, rand);

        // Der Knopf ist immer im Baum (er wird nur ein-/ausgeblendet, damit
        // das Layout beim Antworten nicht springt) — gemessen wird deshalb
        // seine Position, nicht seine Sichtbarkeit.
        final knopf = find.text('Weiter');
        expect(knopf, findsOneWidget,
            reason: 'Weiter-Knopf nicht gefunden');

        final unterkante = tester.getBottomLeft(knopf).dy;
        final sichtbarBis = _kBildschirm.height - rand;
        expect(unterkante, lessThanOrEqualTo(sichtbarBis),
            reason: 'Weiter-Knopf ragt ${unterkante - sichtbarBis} px unter '
                'die System-Navigation');
      });
    }

    testWidgets('der Knopf wandert mit dem Rand nach oben', (tester) async {
      // Der eigentliche Beweis, dass der Rand ÜBERHAUPT ankommt: ein Test,
      // der nur "liegt im sichtbaren Bereich" prüft, wäre auch grün, wenn der
      // Knopf aus einem anderen Grund weit oben sitzt.
      await _pumpeQuiz(tester, 0);
      final ohne = tester.getBottomLeft(find.text('Weiter')).dy;
      await _pumpeQuiz(tester, 48);
      final mit = tester.getBottomLeft(find.text('Weiter')).dy;
      expect(ohne - mit, closeTo(48, 0.5),
          reason: 'Knopf müsste um genau den System-Rand nach oben rücken');
    });
  });
}
