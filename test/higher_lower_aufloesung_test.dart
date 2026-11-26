import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/screens/higher_lower_screen.dart';
import 'package:geomania/services/debug_testhilfen.dart';
import 'package:geomania/theme/app_theme.dart';

/// Die Auflösung bei Higher or Lower: erst zählt der aufgedeckte Wert hoch,
/// dann rollt bei RICHTIG die Trefferzahl um bzw. wackelt bei FALSCH die
/// angetippte Karte — und erst danach geht es weiter.
///
/// Die Kategorie wird über die Debug-Testhilfe festgelegt: Das sperrt
/// zugleich den Ranglisten-Upload, sodass auch der Weg über eine FALSCHE
/// Antwort (Game Over) ohne Firebase durchläuft.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final schrift = FontLoader('Poppins')
      ..addFont(rootBundle.load('fonts/Poppins-Bold.ttf'))
      ..addFont(rootBundle.load('fonts/Poppins-Regular.ttf'));
    await schrift.load();
  });

  tearDown(() => DebugTestHilfen.kategorieErzwingen(null));

  Future<void> starte(WidgetTester tester, {Size groesse = const Size(390, 844)}) async {
    SharedPreferences.setMockInitialValues({});
    await DebugTestHilfen.kategorieErzwingen('population');
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.theme,
      home: const HigherLowerScreen(),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  String land(WidgetTester tester, Finder haelfte) => tester
      .widgetList<Text>(find.descendant(of: haelfte, matching: find.byType(Text)))
      .firstWhere((t) =>
          t.style?.fontSize == 20 && t.style?.color == const Color(0xFF1A1A1A))
      .data!;

  /// Der Wert-Text einer aufgedeckten Hälfte (21 px).
  String wert(WidgetTester tester, Finder haelfte) => tester
      .widgetList<Text>(find.descendant(of: haelfte, matching: find.byType(Text)))
      .firstWhere((t) => t.style?.fontSize == 21)
      .data!;

  /// Index der Hälfte (0 oben, 1 unten), die richtig bzw. falsch ist.
  int haelfteFuer(WidgetTester tester, {required bool richtig}) {
    final kat = rankingCategories.firstWhere((k) => k.id == 'population');
    final oben = countryRankings.firstWhere(
        (c) => c.name == land(tester, find.byKey(kHlObenKey)));
    final unten = countryRankings.firstWhere(
        (c) => c.name == land(tester, find.byKey(kHlUntenKey)));
    final hoeher = kat.getValue(unten)! >= kat.getValue(oben)!;
    final richtigeSeite = hoeher ? 1 : 0;
    return richtig ? richtigeSeite : 1 - richtigeSeite;
  }

  testWidgets('RICHTIG: Wert zählt hoch, dann rollt die Trefferzahl, dann '
      'erst der Wisch', (tester) async {
    await starte(tester);
    final unten = find.byKey(kHlUntenKey);
    final seite = haelfteFuer(tester, richtig: true);
    await tester.tapAt(tester
        .getRect(seite == 1 ? unten : find.byKey(kHlObenKey))
        .center);
    await tester.pump();

    // Mitten im Zählen: der Wert ist noch nicht der Endwert.
    await tester.pump(const Duration(milliseconds: 200));
    final unterwegs = wert(tester, unten);
    await tester.pump(const Duration(milliseconds: 420));
    final fertig = wert(tester, unten);
    expect(unterwegs, isNot(fertig), reason: 'Der Wert stand sofort da');

    // Nach dem Zählen rollt die Trefferzahl: kurz stehen alte und neue Zahl
    // zugleich im Kopf.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // Bis zum Wisch (1150 ms) bleibt die untere Karte unten stehen.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('0'), findsNothing);
    expect(land(tester, unten), isNotEmpty);

    // Wisch durchlaufen lassen.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('FALSCH: Das Zahlenfeld wackelt SOFORT beim Tipp — die Karte '
      'steht, Eingaben gesperrt', (tester) async {
    await starte(tester);
    final seite = haelfteFuer(tester, richtig: false);
    final finder = seite == 1 ? find.byKey(kHlUntenKey) : find.byKey(kHlObenKey);
    await tester.tapAt(tester.getRect(finder).center);
    await tester.pump();

    // Gemessen werden die Karte (ihre Fläche) und das Zahlenfeld (der Wert
    // samt weissem Rahmen). Beim Feld zählt die MITTE: Seine Breite ändert
    // sich beim Hochzählen mit dem Text.
    Rect karte() => tester.getRect(find.descendant(
        of: finder, matching: find.byType(AnimatedContainer)).first);
    Rect feld() => tester.getRect(find.ancestor(
        of: find.descendant(
            of: finder,
            matching: find.byWidgetPredicate(
                (w) => w is Text && w.style?.fontSize == 21)),
        matching: find.byType(Container)).first);

    // 40 ms nach dem Tipp: das Feld ist schon ausgelenkt. Das Wackeln wartet
    // nicht mehr auf das Hochzählen (früher 600 ms).
    await tester.pump(const Duration(milliseconds: 40));
    final waehrend = feld().center.dx;
    final karteWaehrend = karte();

    // Ein Tipp in dieser Zeit verändert nichts.
    await tester.tapAt(tester.getRect(find.byKey(kHlObenKey)).center);
    await tester.tapAt(tester.getRect(find.byKey(kHlUntenKey)).center);
    await tester.pump();
    expect(find.text('0'), findsOneWidget);

    // Nach 400 ms ist das Wackeln vorbei: Ruhelage. Gegen sie gemessen war
    // das Feld eben deutlich ausgelenkt — die Fläche dagegen gar nicht.
    await tester.pump(const Duration(milliseconds: 460));
    final ruhe = feld().center.dx;
    expect((waehrend - ruhe).abs(), greaterThan(2),
        reason: 'Das Zahlenfeld wackelt nicht sofort');
    expect(karte().left, closeTo(karteWaehrend.left, 0.01),
        reason: 'Die rote Fläche darf nicht mitwackeln');

    // Das Ergebnis ist noch nicht da: Es kommt erst bei 1400 ms.
    expect(find.byKey(kHlObenKey), findsOneWidget);
    // Den Weiter-Timer (1400 ms) und die Timer des Speicherns danach
    // auslaufen lassen. Den Wechsel zum Ergebnis selbst prüft der Test
    // nicht: Das Speichern wartet auf echte Ein-/Ausgabe, die im Test nicht
    // abschliesst.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('320 px: kein Überlauf beim Zählen', (tester) async {
    final fehler = <String>[];
    final vorher = FlutterError.onError;
    FlutterError.onError = (d) => fehler.add(d.exceptionAsString());
    try {
      await starte(tester, groesse: const Size(320, 568));
      final seite = haelfteFuer(tester, richtig: true);
      await tester.tapAt(tester
          .getRect(seite == 1 ? find.byKey(kHlUntenKey) : find.byKey(kHlObenKey))
          .center);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    } finally {
      FlutterError.onError = vorher;
    }
    expect(fehler, isEmpty, reason: fehler.take(2).join(' | '));
  });
}
