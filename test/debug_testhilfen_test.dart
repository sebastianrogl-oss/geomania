import 'package:flutter_test/flutter_test.dart';
import 'package:geomania/data/country_rankings.dart';
import 'package:geomania/data/lernpfad_data.dart';
import 'package:geomania/services/station_session_service.dart';
import 'package:geomania/services/debug_testhilfen.dart';
import 'package:geomania/services/sortier_bewertung.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Die Debug-Testhilfen taugen nur, wenn sie das zeigen, was sie versprechen.
// Besonders die Gleichstands-Runden: Löst eine Datenaktualisierung einen der
// Gleichstände still auf, prüft der Debug-Fall am Gerät plötzlich nichts mehr
// — und niemand merkt es.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Die Gleichstands-Runden des Lernpfad-Sortierspiels', () {
    // Gebaut über denselben Generator wie jede echte Station, damit hier
    // genau das geprüft wird, was am Gerät erscheint.
    Future<List<Frage>> runden() => FragenGenerator.generiereFragenFuerStation(
          const LernStation(
            id: '${kDebugGleichstandPraefix}test',
            modus: LernModus.sortierSpiel,
            fragenAnzahl: 3,
            laenderCodes: ['FR'],
            kategorien: [],
            schwierigkeitsgrad: 2,
          ),
        );

    Map<String, double?> werte(Frage f) => (f.meta['werte'] as Map).map(
        (k, v) => MapEntry(k as String, (v as num?)?.toDouble()));

    /// Alle Anordnungen einer Liste.
    List<List<String>> alle(List<String> l) => l.length <= 1
        ? [l]
        : [
            for (var i = 0; i < l.length; i++)
              for (final rest in alle([...l.sublist(0, i), ...l.sublist(i + 1)]))
                [l[i], ...rest],
          ];

    test('drei Runden Sortierspiel mit je fünf verschiedenen Ländern',
        () async {
      final f = await runden();
      expect(f, hasLength(3));
      for (final frage in f) {
        expect(frage.modus, LernModus.sortierSpiel);
        expect(frage.antwortOptionen.toSet(), hasLength(5));
        expect(werte(frage).values, everyElement(isNotNull));
      }
    });

    test('die Gleichstände bestehen in den echten Daten', () async {
      final f = await runden();
      final r1 = werte(f[0]), r2 = werte(f[1]), r3 = werte(f[2]);
      expect(r1['FR'], r1['NZ']);
      expect(r1.values.toSet(), hasLength(4)); // genau ein Paar
      expect(r2['AT'], 0);
      expect(r2['CH'], 0);
      expect(r2['RO'], r2['LB']);
      expect(r2['RO'], greaterThan(0));
      expect(r3['PL'], r3['EE']);
      expect(r3['EE'], r3['KW']);
    });

    test('jede Anordnung der Gleichstände zählt als richtig, sonst keine',
        () async {
      final f = await runden();
      // Runde 1: ein Paar (2 Anordnungen), Runde 2: zwei Paare (2×2),
      // Runde 3: ein Dreier (3! = 6).
      const erwarteteAnzahl = [2, 4, 6];
      for (var r = 0; r < f.length; r++) {
        final frage = f[r];
        final w = werte(frage);
        final korrekt = frage.richtigeAntwort.split(',');
        var richtig = 0;
        for (final zug in alle(korrekt)) {
          // Richtig genau dann, wenn die Werte absteigend stehen — gleich
          // gute Anordnungen eingeschlossen.
          final erwartet = [
            for (var i = 0; i + 1 < zug.length; i++) w[zug[i]]! >= w[zug[i + 1]]!
          ].every((b) => b);
          expect(SortierBewertung.istRichtig(zug, (String iso) => w[iso]),
              erwartet,
              reason: zug.join(','));
          if (erwartet) richtig++;
        }
        expect(richtig, erwarteteAnzahl[r], reason: 'Runde ${r + 1}');
      }
    });

  });

  group('Kategorie erzwingen', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    tearDown(() => DebugTestHilfen.kategorieErzwingen(null));

    test('wirkt und sperrt die Rangliste', () async {
      expect(DebugTestHilfen.erzwungeneKategorie, isNull);
      expect(DebugTestHilfen.ranglisteGesperrt, isFalse);

      await DebugTestHilfen.kategorieErzwingen('corruption');
      expect(DebugTestHilfen.erzwungeneKategorie?.id, 'corruption');
      expect(DebugTestHilfen.ranglisteGesperrt, isTrue);

      await DebugTestHilfen.kategorieErzwingen(null);
      expect(DebugTestHilfen.erzwungeneKategorie, isNull);
      expect(DebugTestHilfen.ranglisteGesperrt, isFalse);
    });

    test('eine unbekannte ID erzwingt nichts', () async {
      await DebugTestHilfen.kategorieErzwingen('inflation');
      expect(DebugTestHilfen.erzwungeneKategorie, isNull);
    });

    test('die beiden neu zu prüfenden Kategorien sind auswählbar', () {
      final ids = rankingCategories.map((k) => k.id).toSet();
      expect(ids, containsAll(['corruption', 'density']));
      expect(ids.any((id) => id.contains('inflation')), isFalse);
    });
  });
}
