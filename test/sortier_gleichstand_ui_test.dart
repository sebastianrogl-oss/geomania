import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geomania/data/countries.dart';
import 'package:geomania/data/lernpfad_data.dart';
import 'package:geomania/screens/station_quiz_screen.dart';
import 'package:geomania/services/station_session_service.dart';

/// Das Lernpfad-Sortierspiel im echten Bildschirm: Karten ziehen, einrasten,
/// prüfen — mit den Debug-Runden, in denen Länder auf demselben Wert stehen.
///
/// Der Test zieht wirklich (Finger runter, bewegen, loslassen), statt die
/// Reihenfolge von aussen zu setzen. Genau das war am Gerät gemeldet: "man
/// kann nicht mehr ziehen und einranken". Und er prüft für die Paare BEIDE
/// Reihenfolgen, weil die Bewertung die einzige gewollte Änderung ist.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String name(String iso) => countries.firstWhere((c) => c.iso2 == iso).name;

  /// Aktuelle Reihenfolge der Karten, von oben nach unten.
  List<String> reihenfolge(WidgetTester tester, List<String> isos) =>
      List.of(isos)
        ..sort((a, b) => tester
            .getCenter(find.text(name(a)))
            .dy
            .compareTo(tester.getCenter(find.text(name(b))).dy));

  /// Zieht die Karte [iso] mit dem Finger auf Platz [ziel] (0 = oben).
  Future<void> ziehe(
      WidgetTester tester, List<String> isos, String iso, int ziel) async {
    final jetzt = reihenfolge(tester, isos);
    final von = jetzt.indexOf(iso);
    if (von == ziel) return;
    final start = tester.getCenter(find.text(name(iso)));
    final zielY = tester.getCenter(find.text(name(jetzt[ziel]))).dy;
    final g = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 50));
    // In kleinen Schritten, wie ein Finger — ein einziger Sprung löst bei
    // ReorderableListView keine Verschiebung aus.
    const schritte = 20;
    final dy = (zielY - start.dy) + (ziel > von ? 10 : -10);
    for (var i = 0; i < schritte; i++) {
      await g.moveBy(Offset(0, dy / schritte));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
  }

  Future<void> sortiere(
      WidgetTester tester, List<String> isos, List<String> soll) async {
    for (var i = 0; i < soll.length; i++) {
      await ziehe(tester, isos, soll[i], i);
    }
    expect(reihenfolge(tester, isos), soll, reason: 'Ziehen hat nicht gegriffen');
  }


  Future<void> starte(WidgetTester tester,
      {Size groesse = const Size(412, 915), LernStation? station}) async {
    SharedPreferences.setMockInitialValues(
        {'onboarding_modus_sortierSpiel': true});
    await tester.binding.setSurfaceSize(groesse);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: StationQuizScreen(
        station: station ??
            LernStation(
              id: '${kDebugGleichstandPraefix}ui_${DateTime.now().microsecondsSinceEpoch}',
              modus: LernModus.sortierSpiel,
              fragenAnzahl: kDebugSortierGleichstand.length,
              laenderCodes: const ['FR'],
              kategorien: const [],
              schwierigkeitsgrad: 2,
            ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// Ein falsch platziertes Land zeigt in der Auflösung seinen getippten
  /// Platz an — kein "(Platz …)" heisst: alles richtig.
  Finder falschMarkiert() => find.textContaining('(Platz');

  /// Prüft und lässt die Auflösung ganz durchlaufen.
  Future<void> pruefen(WidgetTester tester) async {
    await tester.tap(find.text('Reihenfolge prüfen'));
    await tester.pumpAndSettle();
  }

  Future<void> pruefenUndWeiter(WidgetTester tester,
      {required bool perfekt}) async {
    await pruefen(tester);
    expect(falschMarkiert(), perfekt ? findsNothing : findsWidgets);
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
  }

  const r1 = ['FR', 'NZ', 'JP', 'BR', 'NG'];
  const r2 = ['AT', 'CH', 'RO', 'LB', 'NO'];
  const r3 = ['PL', 'EE', 'KW', 'JP', 'NG'];

  testWidgets('normale Bedienung: Karten lassen sich ziehen und rasten ein',
      (tester) async {
    await starte(tester);
    expect(find.text('Reihenfolge prüfen'), findsOneWidget);
    expect(find.byType(ReorderableListView), findsOneWidget);
    // Jede Karte einmal ganz nach oben ziehen — die Liste folgt jedes Mal.
    for (final iso in r1) {
      await ziehe(tester, r1, iso, 0);
      expect(reihenfolge(tester, r1).first, iso);
    }
  });

  testWidgets('"x von 5 richtig sortiert" gibt es nicht mehr', (tester) async {
    await starte(tester);
    await sortiere(tester, r1, ['NG', 'JP', 'FR', 'NZ', 'BR']);
    await pruefen(tester);
    expect(find.textContaining('richtig sortiert'), findsNothing);
    expect(find.textContaining('Perfekte Reihenfolge'), findsNothing);
  });

  for (final paarVorn in [true, false]) {
    testWidgets(
        'Gleichstände: ${paarVorn ? 'erste' : 'andere'} Reihenfolge ist '
        'richtig, und nichts fährt',
        (tester) async {
      await starte(tester);
      // Runde 1: Lebenserwartung, Japan vorn, dann Frankreich = Neuseeland.
      final soll1 = ['JP', ...(paarVorn ? ['FR', 'NZ'] : ['NZ', 'FR']), 'BR', 'NG'];
      await sortiere(tester, r1, soll1);
      await pruefen(tester);
      // Richtig sortiert heisst: Keine Karte bewegt sich, auch die
      // gleichwertigen tauschen nicht mit ihrem Zwilling.
      expect(reihenfolge(tester, r1), soll1);
      expect(falschMarkiert(), findsNothing);
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();

      // Runde 2: Küste. Norwegen vorn, Rumänien = Libanon, dann die beiden
      // Binnenstaaten mit 0.
      final soll2 = [
        'NO',
        ...(paarVorn ? ['RO', 'LB'] : ['LB', 'RO']),
        ...(paarVorn ? ['AT', 'CH'] : ['CH', 'AT']),
      ];
      await sortiere(tester, r2, soll2);
      await pruefen(tester);
      expect(reihenfolge(tester, r2), soll2);
      expect(falschMarkiert(), findsNothing);
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();

      // Runde 3: Dreier-Gleichstand Polen = Estland = Kuwait.
      final soll3 = [
        'JP',
        ...(paarVorn ? ['PL', 'EE', 'KW'] : ['KW', 'PL', 'EE']),
        'NG',
      ];
      await sortiere(tester, r3, soll3);
      await pruefen(tester);
      expect(reihenfolge(tester, r3), soll3);
      expect(falschMarkiert(), findsNothing);
    });
  }

  testWidgets('Gleichstand mit Fehler daneben: der Zwilling bleibt stehen',
      (tester) async {
    await starte(tester);
    // Runde 1 verlassen, Runde 2 (Küste) ist die mit zwei Gleichständen.
    await sortiere(tester, r1, ['JP', 'FR', 'NZ', 'BR', 'NG']);
    await pruefenUndWeiter(tester, perfekt: true);

    // Schweiz VOR Österreich (beide 0) richtig unten — aber Libanon und
    // Rumänien (225 km) über Norwegen. Norwegen muss nach oben fahren,
    // Rumänien und Libanon rücken je einen Platz nach unten und behalten
    // ihre Reihenfolge, die beiden Binnenstaaten bleiben, wo sie sind.
    await sortiere(tester, r2, ['LB', 'RO', 'NO', 'CH', 'AT']);
    await pruefen(tester);
    expect(reihenfolge(tester, r2), ['NO', 'LB', 'RO', 'CH', 'AT']);
  });

  testWidgets('die Karten fahren in die richtige Reihenfolge, gesperrt, '
      'in höchstens 700 ms', (tester) async {
    await starte(tester);
    final falsch = ['NG', 'JP', 'FR', 'NZ', 'BR'];
    await sortiere(tester, falsch, falsch);
    final yOben = tester.getCenter(find.text(name('NG'))).dy;
    final yUnten = tester.getCenter(find.text(name('BR'))).dy;

    await tester.tap(find.text('Reihenfolge prüfen'));
    await tester.pump();
    // Am Anfang steht alles, wie der Spieler es sortiert hat.
    expect(tester.getCenter(find.text(name('NG'))).dy, closeTo(yOben, 0.5));

    // Mitten in der Fahrt: Nigeria ist unterwegs nach unten — irgendwo
    // zwischen seinem alten und seinem neuen Platz.
    await tester.pump(const Duration(milliseconds: 250));
    final yMitte = tester.getCenter(find.text(name('NG'))).dy;
    expect(yMitte, greaterThan(yOben + 10));
    expect(yMitte, lessThan(yUnten - 10));

    // Eingaben sind gesperrt: Weiter tut während der Fahrt nichts.
    await tester.tap(find.text('Weiter'), warnIfMissed: false);
    await tester.pump();
    expect(find.text(name('NG')), findsOneWidget,
        reason: 'Weiter hat während der Fahrt weitergeschaltet');

    // Nach 700 ms ist alles am Ziel, danach bewegt sich nichts mehr.
    await tester.pump(const Duration(milliseconds: 460));
    final nachFahrt = reihenfolge(tester, falsch);
    final yNg = tester.getCenter(find.text(name('NG'))).dy;
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text(name('NG'))).dy, closeTo(yNg, 0.01));
    expect(nachFahrt, ['JP', 'FR', 'NZ', 'BR', 'NG']);
    expect(yNg, closeTo(yUnten, 0.5));
    // Nigeria lag auf Platz 1 und ist als falsch markiert.
    expect(find.text('(Platz 1)'), findsOneWidget);
  });

  testWidgets('Prüfen und Weiter sind derselbe 3D-Knopf', (tester) async {
    await starte(tester);
    final pruefKnopf = tester.getRect(find.ancestor(
        of: find.text('Reihenfolge prüfen'), matching: find.byType(Container)).first);
    await pruefen(tester);
    final weiterKnopf = tester.getRect(find.ancestor(
        of: find.text('Weiter'), matching: find.byType(Container)).first);
    // Gleiche Stelle, gleiche Größe — beim Prüfen springt nichts.
    expect(weiterKnopf, pruefKnopf);
    final deko = tester
        .widget<Container>(find.ancestor(
            of: find.text('Weiter'), matching: find.byType(Container)).first)
        .decoration as BoxDecoration;
    expect(deko.border, isNotNull);
    expect(deko.boxShadow!.single.blurRadius, 0);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('320 px: kein Überlauf, auch mit langen Namen', (tester) async {
    final fehler = <String>[];
    final vorher = FlutterError.onError;
    FlutterError.onError = (d) => fehler.add(d.exceptionAsString());
    try {
      await starte(tester,
          groesse: const Size(320, 568),
          station: const LernStation(
            id: 'test_sortier_320',
            modus: LernModus.sortierSpiel,
            fragenAnzahl: 3,
            laenderCodes: [
              'CF', 'AE', 'BA', 'VC', 'KN', 'ST', 'DO', 'PG', 'GQ', 'CD',
            ],
            kategorien: [],
            schwierigkeitsgrad: 2,
          ));
      // Auf 320x568 liegt der Knopf unter dem sichtbaren Bereich — die
      // Spalte scrollt, wie schon vor der Animation.
      await tester.ensureVisible(find.text('Reihenfolge prüfen'));
      await tester.pumpAndSettle();
      await pruefen(tester);
      await tester.ensureVisible(find.text('Weiter'));
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = vorher;
    }
    expect(fehler, isEmpty, reason: fehler.take(2).join(' | '));
  });
}
