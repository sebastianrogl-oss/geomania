import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/screens/size_it_up_screen.dart';
import 'package:geomania/services/geo_umrisse.dart';
import 'package:geomania/services/size_it_up.dart';
import 'package:geomania/widgets/size_it_up_buehne.dart';

// Rendert Size It Up in PNG-Dateien (test/bilder/), damit sich das Ergebnis
// ohne Gerät ansehen lässt — und vergleicht danach bei jedem Lauf dagegen.
// Ein Bild, das sich ändert, ohne dass jemand es wollte, fällt dadurch auf.
//
// Nach einer BEABSICHTIGTEN Änderung am Aussehen:
//
//     flutter test test/size_it_up_bilder_test.dart --update-goldens
//
// Poppins wird von Hand geladen: Im Test steht sonst nur die Ersatzschrift
// zur Verfügung, und die Ländernamen unter den Umrissen wären Kästchen.
//
// WARUM HIER KEIN pumpAndSettle BEIM SCREEN: Solange die Umrisse laden,
// dreht sich ein CircularProgressIndicator — eine Animation ohne Ende, auf
// die pumpAndSettle ewig wartet. Die Umrisse werden deshalb vorher in
// runAsync geladen (der Dienst hält sie in einem Zwischenspeicher), danach
// genügen ein paar einzelne pump().

Future<void> _ladePoppins() async {
  for (final datei in ['fonts/Poppins-Regular.ttf', 'fonts/Poppins-Bold.ttf']) {
    final bytes = File(datei).readAsBytesSync();
    final lader = FontLoader('Poppins')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await lader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, List<List<Offset>>> ringe;

  setUpAll(() async {
    await _ladePoppins();
    ringe = await ladeGeoRinge();
    await ladeFeineUmrisse(
        ringe, const ['DE', 'FR', 'CL', 'NP', 'ID', 'MN', 'IS', 'PT', 'NZ']);
  });

  Future<void> buehne(WidgetTester tester, String a, String b,
      double verhaeltnis, String name, {double? tipp}) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(760, 740);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'Poppins'),
      home: Scaffold(
        backgroundColor: const Color(0xFFF4F5EE),
        body: Center(
          child: SizedBox(
            width: 380,
            height: 360,
            child: SizeItUpBuehne(
              ringeA: ringe[a]!,
              ringeB: ringe[b]!,
              nameA: a,
              nameB: b,
              verhaeltnis: verhaeltnis,
              tipp: tipp,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(SizeItUpBuehne), matchesGoldenFile('bilder/$name.png'));
  }

  testWidgets('Bühne: Deutschland gegen Frankreich, über den Regler',
      (tester) async {
    await buehne(tester, 'DE', 'FR', kVerhaeltnisMin, 'buehne_de_fr_min');
    await buehne(tester, 'DE', 'FR', 0.5, 'buehne_de_fr_halb');
    await buehne(tester, 'DE', 'FR', 1.0, 'buehne_de_fr_gleich');
    await buehne(tester, 'DE', 'FR', 1.545, 'buehne_de_fr_wahrheit');
    await buehne(tester, 'DE', 'FR', kVerhaeltnisMax, 'buehne_de_fr_max');
  });

  testWidgets('Bühne: schwierige Formen', (tester) async {
    await buehne(tester, 'CL', 'NP', 0.2, 'buehne_cl_np');
    await buehne(tester, 'ID', 'MN', 0.8, 'buehne_id_mn');
    await buehne(tester, 'IS', 'PT', 0.9, 'buehne_is_pt');
  });

  testWidgets('Bühne: die Auflösung mit stehengebliebenem Tipp',
      (tester) async {
    // Tipp zu klein geraten, Wahrheit größer.
    await buehne(tester, 'DE', 'FR', 1.545, 'aufloesung_zu_klein', tipp: 0.7);
    // Tipp zu groß geraten, Wahrheit kleiner.
    await buehne(tester, 'DE', 'FR', 1.545, 'aufloesung_zu_gross', tipp: 4.0);
  });

  /// Baut den Screen auf und wartet, bis die Umrisse stehen.
  Future<void> screen(WidgetTester tester, double breite, double hoehe,
      double skala,
      {List<LaenderPaar> paare = kUebungsPaare,
      double startVerhaeltnis = 1}) async {
    // Die Umrisse VOR dem Aufbau in den Zwischenspeicher holen: Danach ist
    // der Ladevorgang im Screen nur noch ein Microtask, und der Ladekringel
    // steht nie lange genug, um pump() zu beschäftigen.
    await tester.runAsync(() async {
      final r = await ladeGeoRinge();
      await ladeFeineUmrisse(r, {for (final p in paare) ...[p.$1, p.$2]});
    });
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = Size(breite * 2, hoehe * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MediaQuery(
      data: MediaQueryData(
        size: Size(breite, hoehe),
        textScaler: TextScaler.linear(skala),
        padding: const EdgeInsets.only(bottom: 24),
      ),
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'Poppins'),
        home: SizeItUpScreen(
            key: ValueKey((paare, startVerhaeltnis)),
            paare: paare, startVerhaeltnis: startVerhaeltnis),
      ),
    ));
    // DIE UMRISSE WERDEN IM SCREEN SELBST GELADEN, und das geht nur im
    // echten Ereignis-Umlauf: pump() treibt Microtasks, aber keine
    // Asset-Zugriffe. Ohne runAsync zeigte das Bild nur den Ladekringel —
    // und zwar ohne dass irgendetwas fehlschlug.
    await tester.runAsync(() => Future<void>.delayed(
        const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('Der ganze Screen', (tester) async {
    for (final (breite, hoehe, skala, name) in [
      (412.0, 915.0, 1.0, 'screen_handy'),
      (320.0, 568.0, 1.0, 'screen_klein'),
      (320.0, 568.0, 1.5, 'screen_klein_grosse_schrift'),
    ]) {
      await screen(tester, breite, hoehe, skala);
      await expectLater(
          find.byType(SizeItUpScreen), matchesGoldenFile('bilder/$name.png'));
    }
  });

  testWidgets('Die Dämpfung: ×1, ×3, ×5, ×8', (tester) async {
    // Zwischen ×5 und ×8 muss sich sichtbar etwas tun — früher fror die
    // Anzeige dort ein. Deutschland/Frankreich auf Handygröße, dazu
    // Neuseeland/Chile (das lange dünne Land, an dem B einst aus dem Bild
    // lief) auf 320 Pixeln.
    for (final (breite, hoehe, paar, kuerzel) in [
      (412.0, 915.0, ('DE', 'FR'), 'de_fr'),
      (320.0, 568.0, ('NZ', 'CL'), 'klein_nz_cl'),
    ]) {
      for (final (v, name) in [
        (1.0, 'x1'), (3.0, 'x3'), (5.0, 'x5'), (8.0, 'x8'),
        (1 / 8, 'x1_8'),
      ]) {
        await screen(tester, breite, hoehe, 1.0,
            paare: [paar], startVerhaeltnis: v);
        await expectLater(find.byType(SizeItUpScreen),
            matchesGoldenFile('bilder/daempfung_${kuerzel}_$name.png'));
      }
    }
  });

  testWidgets('Die Auflösung: grüner Tipp, graue Wahrheit', (tester) async {
    for (final (breite, hoehe, paar, tipp, name) in [
      // Wahrheit (×3,29) GRÖSSER als der Tipp: Grau ragt über Grün hinaus.
      (412.0, 915.0, ('IS', 'FI'), 1.5, 'aufloesung_is_fi_zu_klein'),
      // Wahrheit (×1,54) KLEINER als der Tipp: Grau liegt auf dem Grün.
      (412.0, 915.0, ('DE', 'FR'), 3.0, 'aufloesung_de_fr_zu_gross'),
      // Wahrheit ×0,28, Tipp weit daneben, auf 320 Pixeln.
      (320.0, 568.0, ('IT', 'AT'), 2.6, 'aufloesung_klein_it_at'),
      // Tipp am Anschlag, große Wahrheit — der Rahmen muss halten.
      (320.0, 568.0, ('NZ', 'CL'), kVerhaeltnisMin,
        'aufloesung_klein_nz_cl_anschlag'),
    ]) {
      await screen(tester, breite, hoehe, 1.0,
          paare: [paar], startVerhaeltnis: tipp);
      final knopf = find.byKey(const ValueKey('size_it_up_knopf'));
      // Auf 320 Pixeln liegt der Knopf unterhalb des Sichtbaren.
      await tester.ensureVisible(knopf);
      await tester.pump();
      await tester.tap(knopf);
      await tester.pump();
      if (name == 'aufloesung_is_fi_zu_klein') {
        // Ein Bild mitten in der Fahrt: Grau unterwegs, Grün steht.
        await tester.pump(const Duration(milliseconds: 110));
        await expectLater(find.byType(SizeItUpScreen),
            matchesGoldenFile('bilder/${name}_unterwegs.png'));
      }
      await tester.pump(const Duration(milliseconds: 1200));
      await expectLater(find.byType(SizeItUpScreen),
          matchesGoldenFile('bilder/$name.png'));
    }
  });

  testWidgets('Der Screen nach dem Bestätigen', (tester) async {
    await screen(tester, 412, 915, 1.0);
    await tester.tap(find.byKey(const ValueKey('size_it_up_knopf')));
    // Die Auflösungs-Fahrt ganz durchlaufen lassen (kFahrtDauer = 900 ms),
    // damit das Bild den Endzustand zeigt und nicht einen Zwischenschritt.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await expectLater(find.byType(SizeItUpScreen),
        matchesGoldenFile('bilder/screen_aufgeloest.png'));
  });
}
