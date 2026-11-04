import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geomania/data/lernpfad_data.dart';
import 'package:geomania/screens/station_quiz_screen.dart';
import 'package:geomania/services/sound_service.dart';

// Der kurze Ton VOR der Coiny-Zwischenanimation.
//
// ══ WAS ER WAR ═════════════════════════════════════════════════════════════
//
// Der Halbzeit-Moment selbst spielt keinen Klang — er zeigt ein Video, und die
// acht Videodateien haben gar keine Tonspur. Der Ton kam vom Weiter-Tipp, der
// den Moment auslöst: Der ist derselbe gewöhnliche Weiter-Tipp wie jeder
// andere und meldete sich mit Klang.knopf (157 ms, also genau "ein kurzer
// Ton"), unmittelbar bevor die Animation einsetzte.
//
// ══ WIE DAS HIER PRÜFBAR IST ═══════════════════════════════════════════════
//
// Im Test gibt es keinen Audio-Stack, also auch keine geladenen Spieler.
// SoundService merkt sich einen ausgelösten Klang dann in seiner Nachreich-
// Liste, statt ihn zu verwerfen — SoundService.ausgeloestOhneSpieler legt
// genau die offen. Was die App abspielen WOLLTE, ist damit ablesbar, ohne die
// Plattform-Kanäle nachzubauen.
//
// Zweite Voraussetzung: knopfRueckmeldung gibt einen haptischen Klick, WENN
// das Gerät kann, und nur sonst den Ton. HaptikService.initialisieren() läuft
// hier nicht, kannVibrieren ist damit falsch — der Test sieht also genau den
// Zweig, um den es geht.
//
// Der zweite Test ist der wichtigere: Nicht-Klingen ist leicht zu erreichen,
// indem man die Rückmeldung ganz abschaltet. Er hält fest, dass jeder ANDERE
// Weiter-Tipp weiter klingt.

const _kBildschirm = Size(412, 915);

/// Eine Station mit genug Fragen, dass der Halbzeit-Moment vorkommt
/// (mindestens vier; er erscheint bei Index fragenAnzahl ~/ 2).
LernStation _station() => LernStation(
      id: 'test_halbzeit',
      // Ein Modus mit dem gemeinsamen Weiter-Knopf und ohne Texteingabe.
      modus: LernModus.hauptstaedteMultiple,
      fragenAnzahl: 6,
      laenderCodes: const [
        'DE', 'FR', 'IT', 'ES', 'PL', 'SE', 'NO', 'GR', 'PT', 'NL',
      ],
      kategorien: const [],
      schwierigkeitsgrad: 2,
    );

Future<void> _pumpe(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({
    for (final m in LernModus.values) 'onboarding_modus_${m.name}': true,
  });
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = _kBildschirm;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: StationQuizScreen(station: _station())));
  await tester.pumpAndSettle();
}

/// Beantwortet die aktuelle Frage (egal ob richtig) und tippt Weiter.
///
/// Gibt zurück, ob nach dem Weiter-Tipp der Halbzeit-Moment steht.
Future<bool> _frageUndWeiter(WidgetTester tester) async {
  // Die erste Antwortmöglichkeit — richtig oder falsch spielt für den Ton
  // keine Rolle, beide Wege laufen durch denselben Weiter-Handler.
  await tester.tap(find.byType(InkWell).first);
  await tester.pumpAndSettle();

  SoundService.ausgeloesteVergessen();
  await tester.tap(find.text('Weiter'));
  await tester.pumpAndSettle();
  // Der Halbzeit-Moment ist daran zu erkennen, dass die Frage verschwunden
  // ist und stattdessen ein Spruch samt Videofläche steht. Verlässlicher als
  // ein Textvergleich: im Halbzeit-Moment gibt es keine Antwortmöglichkeiten.
  return find.byType(InkWell).evaluate().isEmpty;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(SoundService.ausgeloesteVergessen);

  testWidgets('der Tipp, der die Zwischenanimation auslöst, bleibt still',
      (tester) async {
    await _pumpe(tester);

    var halbzeitErreicht = false;
    for (var i = 0; i < 6 && !halbzeitErreicht; i++) {
      halbzeitErreicht = await _frageUndWeiter(tester);
    }

    expect(halbzeitErreicht, isTrue,
        reason: 'Halbzeit-Moment in sechs Fragen nicht erreicht — dann prüft '
            'dieser Test nichts');
    expect(SoundService.ausgeloestOhneSpieler, isNot(contains(Klang.knopf)),
        reason: 'Der Knopfton klingt noch unmittelbar vor der '
            'Zwischenanimation');
  });

  testWidgets('jeder andere Weiter-Tipp meldet sich unverändert',
      (tester) async {
    await _pumpe(tester);

    // Der ERSTE Weiter-Tipp: bis zur Halbzeit sind es mehrere Fragen, dieser
    // löst sie also sicher nicht aus.
    final halbzeit = await _frageUndWeiter(tester);
    expect(halbzeit, isFalse,
        reason: 'der erste Tipp darf die Halbzeit noch nicht auslösen');
    expect(SoundService.ausgeloestOhneSpieler, contains(Klang.knopf),
        reason: 'Der gewöhnliche Weiter-Knopf hat seine Rückmeldung verloren');
  });

  testWidgets('die Zwischenanimation selbst löst keinen Klang aus',
      (tester) async {
    await _pumpe(tester);

    var halbzeitErreicht = false;
    for (var i = 0; i < 6 && !halbzeitErreicht; i++) {
      halbzeitErreicht = await _frageUndWeiter(tester);
    }
    expect(halbzeitErreicht, isTrue);

    // Die Animation läuft an: Bild bei 150 ms, Spruch bei 450, Weiter-Knopf
    // bei 650. In dieser ganzen Zeit darf nichts klingen.
    SoundService.ausgeloesteVergessen();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(SoundService.ausgeloestOhneSpieler, isEmpty,
        reason: 'Während der Zwischenanimation wird ein Klang ausgelöst');
  });
}
