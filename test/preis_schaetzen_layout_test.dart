import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:geomania/screens/preis_schaetzen_screen.dart';
import 'package:geomania/widgets/app_knopf.dart';
import 'package:geomania/widgets/schaetz_balken.dart';

// Das große Schätzen: Knopf unten, über dem Systemrand — mit Gestenbalken
// (24 px) und Drei-Knopf-Leiste (48 px), auf 320 px bei Schriftskala 1,5.
// Beim Auflösen darf der Knopf nicht springen, und nichts darf überlaufen.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final d in ['fonts/Poppins-Regular.ttf', 'fonts/Poppins-Bold.ttf']) {
      final b = File(d).readAsBytesSync();
      await (FontLoader('Poppins')..addFont(Future.value(ByteData.view(b.buffer)))).load();
    }
  });
  for (final (s, skala, unten, k) in [
    (const Size(412, 915), 1.0, 24.0, 'handy'),
    (const Size(412, 915), 1.0, 48.0, 'handy_3knopf'),
    (const Size(360, 640), 1.0, 48.0, 'mittel_360'),
    (const Size(320, 568), 1.5, 24.0, 'klein_320_1.5'),
  ]) {
    testWidgets('Knopf unten, kein Überlauf: $k', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final fehler = <String>[];
      final vorher = FlutterError.onError;
      FlutterError.onError = (d) => fehler.add(d.exceptionAsString());
      tester.view.devicePixelRatio = 2; tester.view.physicalSize = s * 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(size: s, textScaler: TextScaler.linear(skala), padding: EdgeInsets.only(top: 24, bottom: unten), viewPadding: EdgeInsets.only(top: 24, bottom: unten)),
        child: MaterialApp(theme: ThemeData(fontFamily: 'Poppins'), home: const PreisSchaetzenScreen())));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 300));
      final balken = find.byType(SchaetzBalken);
      await tester.ensureVisible(balken); await tester.pump();
      final r = tester.getRect(balken);
      await tester.tapAt(Offset(r.left + r.width * 0.3, r.center.dy)); await tester.pump(const Duration(milliseconds: 300));
      final knopf = find.byType(AppKnopf);
      await tester.ensureVisible(knopf); await tester.pumpAndSettle();
      final kr = tester.getRect(knopf);
      expect(kr.bottom + 4, lessThanOrEqualTo(s.height - unten), reason: 'Knopf kollidiert mit Systemrand');
      await tester.tap(find.text('Bestätigen')); await tester.pump(); await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.getRect(knopf).bottom, closeTo(kr.bottom, 0.5), reason: 'Knopf springt beim Auflösen');
      FlutterError.onError = vorher;
      expect(fehler, isEmpty, reason: fehler.join(' | '));
    });
  }
}
