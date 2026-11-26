import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:geomania/services/fortschritt_service.dart';
import 'package:geomania/services/streak_ziel_service.dart';
import 'package:geomania/widgets/kennzahl_erklaerung.dart';

/// Die Serien-Ansicht: Flamme, Ziel, Kalender.
///
/// Geprüft wird vor allem, WANN das Ziel erscheint — drei Zustände der
/// Zielabfrage führen zu drei verschiedenen Antworten, und der mittlere
/// ("noch offen") ist der, den man leicht falsch macht — und was der
/// Kalender als gespielt zeigt.
///
/// Kein pumpAndSettle: Die Flamme ist eine Endlos-Animation, der Baum kommt
/// nie zur Ruhe. Stattdessen wird gezielt gepumpt.
void main() {
  /// Sonntag, 22.11.2026 — die letzte Kalenderzeile ist die Woche 16.–22.
  final heute = DateTime(2026, 11, 22, 10);

  setUpAll(() async {
    final schrift = FontLoader('Poppins')
      ..addFont(rootBundle.load('fonts/Poppins-Bold.ttf'))
      ..addFont(rootBundle.load('fonts/Poppins-Regular.ttf'));
    await schrift.load();
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> warte(WidgetTester tester) async {
    // Die Ansicht liest Ziel und Spieltage selbst aus den Einstellungen —
    // der Dialog erscheint deshalb erst nach ein paar Durchläufen.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> oeffne(
    WidgetTester tester, {
    required int streak,
    VoidCallback? onZielSetzen,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (kontext) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => zeigeStreakErklaerung(
                kontext,
                streak: streak,
                onZielSetzen: onZielSetzen,
                heute: heute,
              ),
              child: const Text('los'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('los'));
    await warte(tester);
  }

  testWidgets('Kopf und Knopf stehen da, keine Erklärabsätze mehr',
      (tester) async {
    await oeffne(tester, streak: 3);
    expect(find.text('Deine Serie'), findsOneWidget);
    expect(find.text('Alles klar'), findsOneWidget);
    expect(find.textContaining('Die Flamme zählt'), findsNothing);
    expect(find.byType(StreakKalender), findsOneWidget);
  });

  group('Ziel gesetzt', () {
    testWidgets('Fortschritt als "X / Y Tage" mit Balken', (tester) async {
      await StreakZielService.setzeZiel(14);
      await oeffne(tester, streak: 3);

      expect(find.text('Dein Ziel'), findsOneWidget);
      expect(find.text('3 / 14 Tage'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('der Balken zeigt den Anteil', (tester) async {
      await StreakZielService.setzeZiel(14);
      await oeffne(tester, streak: 7);
      final balken = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(balken.value, closeTo(0.5, 0.001));
    });

    testWidgets('über dem Ziel: echter Wert, voller Balken', (tester) async {
      await StreakZielService.setzeZiel(14);
      await oeffne(tester, streak: 20);

      // "20 / 14" liest sich als "darüber". Ein bei 14 angehaltener Zähler
      // sähe aus wie ein Fehler.
      expect(find.text('20 / 14 Tage'), findsOneWidget);
      final balken = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(balken.value, 1.0);
    });
  });

  group('Kein Ziel', () {
    testWidgets('solange die Frage noch aussteht: gar nichts', (tester) async {
      // Der Fall, den man leicht falsch macht. Die App fragt nach ein paar
      // Stationen von sich aus; hier schon einen Hinweis zu setzen hiesse,
      // dieselbe Frage zweimal zu stellen.
      await oeffne(tester, streak: 3, onZielSetzen: () {});
      expect(find.text('Dein Ziel'), findsNothing);
      expect(find.text('Ziel setzen'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('nach einmal "Später" immer noch nichts', (tester) async {
      await StreakZielService.vertagt();
      await oeffne(tester, streak: 3, onZielSetzen: () {});
      expect(find.text('Ziel setzen'), findsNothing);
    });

    testWidgets('nach zweimal "Später" gibt es einen Weg zurück',
        (tester) async {
      // Jetzt fragt die App nie wieder von selbst. Ohne diesen Weg käme man
      // an ein Ziel gar nicht mehr heran.
      await StreakZielService.vertagt();
      await StreakZielService.vertagt();
      expect(await StreakZielService.stand(), ZielStand.erledigt);

      var getippt = 0;
      await oeffne(tester, streak: 3, onZielSetzen: () => getippt++);
      expect(find.text('Ziel setzen'), findsOneWidget);
      await tester.tap(find.text('Ziel setzen'));
      expect(getippt, 1);
    });

    testWidgets('der Weg zurück schliesst NUR den Dialog', (tester) async {
      // Der Dialog liegt in einem GestureDetector, der bei jedem Tipp
      // daneben schliesst. Löste der beim Tipp auf "Ziel setzen" mit aus,
      // würde zweimal geschlossen — im Profil flöge man aus dem Profil.
      await StreakZielService.vertagt();
      await StreakZielService.vertagt();
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (kontext) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => zeigeStreakErklaerung(
                  kontext,
                  streak: 3,
                  onZielSetzen: () => Navigator.of(kontext).pop(),
                  heute: heute,
                ),
                child: const Text('los'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('los'));
      await warte(tester);
      await tester.tap(find.text('Ziel setzen'));
      await warte(tester);

      expect(find.text('Deine Serie'), findsNothing, reason: 'Dialog ist zu');
      expect(find.text('los'), findsOneWidget, reason: 'Screen steht noch');
    });

    testWidgets('ohne Rückruf wird auch nichts angeboten', (tester) async {
      await StreakZielService.vertagt();
      await StreakZielService.vertagt();
      await oeffne(tester, streak: 3);
      expect(find.text('Ziel setzen'), findsNothing);
    });
  });

  group('Kalender', () {
    Future<void> zeige(WidgetTester tester, Set<String> tage, DateTime h) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 260,
                child: StreakKalender(
                    key: ValueKey(h), spieltage: tage, heute: h),
              ),
            ),
          ),
        ));

    final zurueck = find.byKey(const ValueKey('monat_zurueck'));
    final vor = find.byKey(const ValueKey('monat_vor'));

    testWidgets('zeigt den laufenden Monat mit allen Tagen', (tester) async {
      await zeige(tester, const {}, heute);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
      expect(find.text('31'), findsNothing);
    });

    testWidgets('feste Höhe: Monat mit 4 und mit 6 Wochenzeilen gleich hoch',
        (tester) async {
      // November 2026 beginnt an einem Sonntag: sechs Zeilen.
      await zeige(tester, const {}, heute);
      final sechs = tester.getSize(find.byType(StreakKalender)).height;
      // Februar 2027 beginnt an einem Montag und hat 28 Tage: vier Zeilen.
      await zeige(tester, const {}, DateTime(2027, 2, 10));
      final vier = tester.getSize(find.byType(StreakKalender)).height;
      expect(vier, sechs);
    });

    testWidgets('vorwärts im laufenden Monat gesperrt', (tester) async {
      await zeige(tester, {'2026-10-03'}, heute);
      await tester.tap(vor);
      await tester.pump();
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('zurück bis zum Monat des ersten Spieltags, nicht weiter',
        (tester) async {
      await zeige(tester, {'2026-10-03', '2026-11-22'}, heute);
      await tester.tap(zurueck);
      await tester.pump();
      expect(find.text('Oktober 2026'), findsOneWidget);
      await tester.tap(zurueck);
      await tester.pump();
      expect(find.text('Oktober 2026'), findsOneWidget,
          reason: 'September ist leer — kein Blatt dorthin');
      await tester.tap(vor);
      await tester.pump();
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('höchstens zwei Monate zurück', (tester) async {
      // Ein uralter Tag (könnte über den Sync kommen) öffnet nicht das ganze
      // Jahr.
      await zeige(tester, {'2026-01-05'}, heute);
      for (var i = 0; i < 5; i++) {
        await tester.tap(zurueck);
        await tester.pump();
      }
      expect(find.text('September 2026'), findsOneWidget);
    });

    testWidgets('ohne Spieltage kein Zurückblättern', (tester) async {
      await zeige(tester, const {}, heute);
      await tester.tap(zurueck);
      await tester.pump();
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('Blättern schliesst die Ansicht nicht', (tester) async {
      SharedPreferences.setMockInitialValues({
        'lp_streak': 30,
        'lp_letzte_akt': heute.toIso8601String(),
      });
      await oeffne(tester, streak: 30);
      await tester.tap(zurueck);
      await tester.pump();
      expect(find.text('Oktober 2026'), findsOneWidget);
      expect(find.text('Deine Serie'), findsOneWidget);
    });
  });

  testWidgets('Kein Überlauf bei 320 x 480 und Schriftskala 1,5',
      (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await StreakZielService.setzeZiel(365);
    SharedPreferences.setMockInitialValues({
      'lp_streak': 100,
      'lp_letzte_akt': heute.toIso8601String(),
      'streak_ziel_tage': 365,
      'streak_ziel_stand': 'erledigt',
    });

    final fehler = <String>[];
    final vorher = FlutterError.onError;
    FlutterError.onError = (details) => fehler.add(details.exceptionAsString());
    try {
      await tester.pumpWidget(MaterialApp(
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: w!,
        ),
        home: Builder(
          builder: (kontext) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => zeigeStreakErklaerung(kontext,
                    streak: 100, heute: heute),
                child: const Text('los'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('los'));
      await warte(tester);
    } finally {
      FlutterError.onError = vorher;
    }
    expect(fehler, isEmpty,
        reason: 'Layout läuft über: ${fehler.take(2).join(" | ")}');
    // Die Woche mit heute steht ganz im Bild.
    final heuteZelle = tester.getRect(find.text('22').last);
    expect(heuteZelle.bottom, lessThanOrEqualTo(480));
    expect(find.text('Alles klar'), findsOneWidget);
  });

  // ── Spieltage: Speichern und Herleiten ────────────────────────────────────

  group('Spieltage', () {
    test('die laufende Serie wird exakt hergeleitet', () {
      final tage = FortschrittService.spieltageAus(
        gespeichert: null,
        streak: 3,
        letzteAktivitaet: '2026-11-22T10:00:00.000',
      );
      expect(tage, {'2026-11-20', '2026-11-21', '2026-11-22'});
    });

    test('über den Monatswechsel', () {
      final tage = FortschrittService.spieltageAus(
        gespeichert: null,
        streak: 3,
        letzteAktivitaet: '2026-11-01T08:00:00.000',
      );
      expect(tage, {'2026-10-30', '2026-10-31', '2026-11-01'});
    });

    test('gespeicherte und hergeleitete Tage werden vereinigt', () {
      final tage = FortschrittService.spieltageAus(
        gespeichert: ['2026-11-01', '2026-11-21'],
        streak: 2,
        letzteAktivitaet: '2026-11-22T10:00:00.000',
      );
      expect(tage, {'2026-11-01', '2026-11-21', '2026-11-22'});
    });

    test('ohne Serie nichts hergeleitet', () {
      expect(
        FortschrittService.spieltageAus(
            gespeichert: null, streak: 0, letzteAktivitaet: null),
        isEmpty,
      );
    });

    test('gekürzt auf die jüngsten Tage, aufsteigend', () {
      final viele = {
        for (var i = 1; i <= 80; i++)
          FortschrittService.spieltagSchluessel(DateTime(2026, 1, i)),
      };
      final kurz = FortschrittService.spieltageKuerzen(viele);
      expect(kurz.length, FortschrittService.kSpieltageBehalten);
      expect(kurz.last, FortschrittService.spieltagSchluessel(DateTime(2026, 1, 80)));
      expect(kurz, [...kurz]..sort());
    });

    test('streakAktualisieren speichert die alte Serie, bevor sie reisst',
        () async {
      // Alte Serie: 4 Tage bis vor einer Woche. Heute wird wieder gespielt —
      // die Zahl springt auf 1, die alten Tage müssen trotzdem bleiben.
      final jetzt = DateTime.now();
      final vorWoche = DateTime(jetzt.year, jetzt.month, jetzt.day - 7, 12);
      SharedPreferences.setMockInitialValues({
        'lp_streak': 4,
        'lp_letzte_akt': vorWoche.toIso8601String(),
      });
      final (vorher, nachher) = await FortschrittService.streakAktualisieren();
      expect((vorher, nachher), (4, 1));

      final tage = await FortschrittService.spieltage();
      String k(int n) => FortschrittService.spieltagSchluessel(
          DateTime(jetzt.year, jetzt.month, jetzt.day - n));
      expect(tage, containsAll([k(0), k(7), k(8), k(9), k(10)]));
      expect(tage, isNot(contains(k(6))));
      expect(tage, isNot(contains(k(11))));
    });
  });
}
