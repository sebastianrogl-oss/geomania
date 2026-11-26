import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:geomania/screens/rangliste_screen.dart';
import 'package:geomania/services/locale_service.dart';
import 'package:geomania/services/rangliste_service.dart';

/// Eine Zeile der Tagesrangliste im engsten Fall: 320 px Breite bei
/// Schriftskala 1,5. Der ganze Screen hängt an Firestore — die Zeile lässt
/// sich allein bauen.
void main() {
  Future<void> zeige(
    WidgetTester tester,
    RanglistenEintrag eintrag, {
    String sprache = 'de',
  }) async {
    LocaleService.sprache.value = sprache;
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: RangZeile(eintrag: eintrag),
          ),
        ),
      ),
    ));
    await tester.pump();
  }

  RanglistenEintrag eintrag({num wert = 437, String name = 'Sebastian'}) =>
      RanglistenEintrag(
        rang: 1,
        uid: 'u1',
        name: name,
        wert: wert,
        istIch: false,
      );

  testWidgets('zeigt die Punktzahl als ganze Zahl', (tester) async {
    await zeige(tester, eintrag());
    expect(find.text('437'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
  });

  for (final sprache in ['de', 'en']) {
    testWidgets('320 px, Skala 1,5, $sprache — nichts läuft über',
        (tester) async {
      // Ein langer Name ist der harte Fall: Er darf schrumpfen, die Zahl
      // rechts nicht.
      await zeige(tester, eintrag(name: 'Maximiliane Schwarzenberger'),
          sprache: sprache);
      expect(tester.takeException(), isNull);
      expect(find.text('437'), findsOneWidget);
    });
  }

  testWidgets('auch eine lange Zahl passt', (tester) async {
    await zeige(tester, eintrag(wert: 123456789));
    expect(tester.takeException(), isNull);
  });

  tearDown(() => LocaleService.sprache.value = 'de');
}
