import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;

/// Länder-Umrisse: Laden, Säubern, flächentreu projizieren.
///
/// ══ WARUM ES DIESE DATEI GIBT ══════════════════════════════════════════════
///
/// Der ganze Block stand in station_quiz_screen.dart, wo er für die
/// Umriss-Modi des Lernpfads entstanden ist. "Size It Up" braucht genau
/// dasselbe — und zwar nicht ungefähr, sondern bis auf den letzten Sonderfall:
/// Russland über den Antimeridian, Französisch-Guayana als Exklave, Svalbard
/// bei Norwegen, die gelockerte Flächenschwelle für Inselstaaten. Jede dieser
/// Regeln ist an den Daten gemessen und trägt ihre Begründung im Kommentar.
///
/// Eine zweite Fassung davon wäre eine zweite Stelle, an der sie auseinander
/// laufen können — und der Fehler fiele erst auf, wenn in einem der beiden
/// Spiele ein Land als zwei unzusammenhängende Flecken erscheint. Deshalb
/// WORTGLEICH hierher verschoben; geändert sind nur die vier Namen, die nach
/// aussen gebraucht werden.
///
/// ══ ZWEI PROJEKTIONEN, ZWEI ZWECKE ═════════════════════════════════════════
///
/// [laeaProjektion] ist flächentreu und gehört zu allem, was Grössen
/// VERGLEICHT. Die Mercator-Projektion, mit der die Umrisse im Quiz gezeichnet
/// werden, ist das ausdrücklich nicht — sie streckt Flächen mit dem Quadrat
/// des Breitengrad-Kosinus, Grönland erschiene dort so gross wie Afrika.

// ── Geo-Cache (einmal laden, überall nutzen) ──────────────────────────────────

Map<String, List<List<Offset>>>? _geoCache;

/// Schritt 1: ne_10m als Basis laden (alle Länder, hohe Qualität, ein Netzwerk-Call)
Future<Map<String, List<List<Offset>>>> ladeGeoRinge() async {
  if (_geoCache != null) return _geoCache!;
  final raw = await rootBundle.loadString('assets/geo/ne_10m_countries.geojson');
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final features = json['features'] as List;
  // Rohe Ringe zuerst je ISO-Code SAMMELN statt sofort überschreiben: manche
  // Länder haben mehrere Features mit demselben ISO_A2 (z.B. Frankreich +
  // das winzige Clipperton-Atoll, Kasachstan + die Enklave Baikonur,
  // Brasilien + Inselterritorien, Australien + Außengebiete) — ein simples
  // rings[iso2] = ... hätte die Hauptlandmasse durch das zufällig zuletzt
  // gelesene Fragment ersetzt (führte z.B. dazu, dass für FR nur noch
  // Clipperton Island statt Frankreich gerendert wurde).
  final rohRinge = <String, List<List<Offset>>>{};
  for (final f in features) {
    final props = f['properties'] as Map<String, dynamic>;
    final iso2Raw = props['ISO_A2'] as String? ?? '';
    final iso2 = iso2Raw == '-99'
        ? (props['ISO_A2_EH'] as String? ?? '')
        : iso2Raw;
    if (iso2 == 'AQ' || iso2.isEmpty || iso2 == '-99') continue;
    final geo = f['geometry'] as Map<String, dynamic>;
    final type = geo['type'] as String;
    final coords = geo['coordinates'] as List;
    final rs = <List<Offset>>[];
    if (type == 'Polygon') {
      rs.add(_ring(coords[0] as List));
    } else if (type == 'MultiPolygon') {
      for (final poly in coords) {
        rs.add(_ring((poly as List)[0] as List));
      }
    }
    if (rs.isNotEmpty) (rohRinge[iso2] ??= []).addAll(rs);
  }
  final rings = <String, List<List<Offset>>>{
    for (final e in rohRinge.entries) e.key: _nachbearbeiteRinge(e.key, e.value),
  };
  _geoCache = rings;
  return rings;
}

/// Inselstaaten/-reiche Länder, bei denen Küsten- bzw. Hauptinseln fester
/// Bestandteil des erkennbaren Umrisses sind — hier greift NUR der (auf 0,5%
/// gelockerte) Flächenfilter, aber NICHT der Exklaven-Distanzfilter, sonst
/// würden z.B. Japans Hokkaido/Kyushu/Shikoku oder Neuseelands Südinsel als
/// "zu weit entfernt" verworfen. Portugal bewusst NICHT hier: Azoren/Madeira
/// sollen für den Umriss-Quiz gerade weggefiltert werden (siehe
/// kLandspezifischeMaxDistanz).
const Set<String> kInselLaenderBehalten = {
  'DK', 'NO', 'FI', 'EE', 'HR', 'GR', 'ID', 'PH', 'JP', 'NZ', 'IS',
  'GB', 'IE', 'CU', 'SB', 'VU', 'PG', 'FJ',
};

/// Länderspezifisch verschärfte Exklaven-Distanzschwelle (siehe
/// _entferneWeitEntfernteExklaven) für Länder mit einer bekannten, weit
/// entfernten Übersee-Region, die für den Umriss-Quiz nicht mit ins Bild
/// soll. FR bewusst 10° statt der ursprünglich angefragten 5°: bei 5° würde
/// auch Korsika (~8,6° vom Festlands-Schwerpunkt) mit rausgefiltert werden,
/// das anders als Französisch-Guayana (~70°) zum allgemein erkannten
/// Frankreich-Umriss dazugehört (vergleichbar mit Sizilien/Sardinien bei
/// Italien, die bei ~5° Abstand liegen und bewusst erhalten bleiben).
const Map<String, double> kLandspezifischeMaxDistanz = {
  'PT': 5, // nur iberische Halbinsel, ohne Azoren/Madeira
  'ES': 8, // ohne Kanarische Inseln, Balearen (~6°) bleiben
  'FR': 10, // ohne Französisch-Guayana, Korsika (~8,6°) bleibt
  'CL': 10, // ohne Osterinsel
};

/// Länderspezifische Nachbearbeitung nach dem allgemeinen Flächen-Filter.
/// Norwegen: Svalbard liegt als eigener Ring weit nördlich vom Festland
/// getrennt (ca. 74-81°N, Festland bis Nordkapp nur ~71°N) und wird im
/// Umriss-Quiz bewusst weggelassen — sonst wirkt die Silhouette wie zwei
/// unzusammenhängende Flecken statt einem erkennbaren Festlands-Umriss.
List<List<Offset>> _nachbearbeiteRinge(String iso2, List<List<Offset>> rs) {
  final minFlaechenAnteil = kInselLaenderBehalten.contains(iso2) ? 0.005 : 0.01;
  final nachFlaeche =
      _filterRings(_entzerreAntimeridian(rs), minFlaechenAnteil: minFlaechenAnteil);
  final gefiltert = kInselLaenderBehalten.contains(iso2)
      ? nachFlaeche
      : _entferneWeitEntfernteExklaven(nachFlaeche,
          schwelleGrad: kLandspezifischeMaxDistanz[iso2] ?? 45.0);
  if (iso2 != 'NO' || gefiltert.length <= 1) return gefiltert;
  double avgLat(List<Offset> r) =>
      r.map((p) => p.dy).reduce((a, b) => a + b) / r.length;
  final ohneSvalbard = gefiltert.where((r) => avgLat(r) < 73.0).toList();
  return ohneSvalbard.isEmpty ? gefiltert : ohneSvalbard;
}

/// Manche Länder-Geometrien in ne_10m enthalten neben dem Kernland auch weit
/// entfernte Übersee-Gebiete mit demselben ISO-Code — z.B. Französisch-
/// Guayana (Südamerika, ~70° von Frankreich entfernt) oder Alaska (~59° von
/// den kontinentalen USA entfernt). Diese Gebiete sind flächenmäßig nicht
/// winzig und überleben daher den reinen Prozent-Filter oben, würden aber als
/// gemeinsame BoundingBox mit dem Kernland dessen Silhouette auf einen
/// unkenntlichen Fleck in der Ecke schrumpfen lassen. Default-Schwelle 45°:
/// empirisch an den ne_10m-Daten kalibriert — liegt bequem zwischen den
/// größten legitimen Archipel-Abständen (Tasmanien ~22°, Kiribati-Inseln bis
/// ~30°, Azoren ~20°) und den beiden bekannten Exklaven-Fällen (Guayana
/// ~70°, Alaska ~59°), sodass echte Archipel-Staaten unangetastet bleiben.
/// Für Länder mit bekannter Übersee-Exklave wird stattdessen die engere
/// Schwelle aus kLandspezifischeMaxDistanz übergeben.
List<List<Offset>> _entferneWeitEntfernteExklaven(List<List<Offset>> rs,
    {double schwelleGrad = 45.0}) {
  if (rs.length <= 1) return rs;
  Offset centroid(List<Offset> r) {
    double sx = 0, sy = 0;
    for (final p in r) {
      sx += p.dx;
      sy += p.dy;
    }
    return Offset(sx / r.length, sy / r.length);
  }

  double bboxArea(List<Offset> r) {
    double minX = r[0].dx, maxX = r[0].dx, minY = r[0].dy, maxY = r[0].dy;
    for (final p in r) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return (maxX - minX) * (maxY - minY);
  }

  final areas = rs.map(bboxArea).toList();
  final kernIdx = areas.indexOf(areas.reduce(max));
  final kernMitte = centroid(rs[kernIdx]);
  final ergebnis = [
    for (var i = 0; i < rs.length; i++)
      if ((centroid(rs[i]) - kernMitte).distance <= schwelleGrad) rs[i],
  ];
  return ergebnis.isEmpty ? rs : ergebnis;
}

/// Länder, die den Antimeridian (±180°) durchqueren (Russland via Tschukotka,
/// Fidschi, USA via die Aleuten, grenzwertig auch Kiribati/Neuseeland) ergeben
/// mit rohen Längengrad-Werten eine Bounding-Box, die fast den gesamten
/// Globus umfasst — die eigentliche Landmasse wird dadurch auf einen
/// winzigen Streifen zusammengequetscht (sichtbar z.B. bei Russland: ein
/// Fragment bei -179° und eines bei +179° liegen in rohen Lng-Werten fast
/// 360° auseinander statt ~2°). Erkennung: ein naiver Lng-Sprung > 180°
/// zwischen dem west- und östlichsten Punkt ist bei echten Ländern (anders
/// als beim Antimeridian-Sprung) praktisch ausgeschlossen. Fix: negative
/// Längengrade um 360° verschieben, damit z.B. Tschukotka (-179°) und
/// Kaliningrad (+19°) einen zusammenhängenden Wertebereich statt eines
/// Sprungs bei ±180° ergeben.
List<List<Offset>> _entzerreAntimeridian(List<List<Offset>> rs) {
  double minLng = double.infinity, maxLng = double.negativeInfinity;
  for (final r in rs) {
    for (final p in r) {
      if (p.dx < minLng) minLng = p.dx;
      if (p.dx > maxLng) maxLng = p.dx;
    }
  }
  if (maxLng - minLng <= 180) return rs;
  return rs
      .map((r) => r.map((p) => Offset(p.dx < 0 ? p.dx + 360 : p.dx, p.dy)).toList())
      .toList();
}

/// Welche Einzeldateien es überhaupt gibt — einmal je Programmlauf aus dem
/// Asset-Verzeichnis gelesen.
///
/// ══ WARUM NICHT EINFACH VERSUCHEN UND FANGEN ═══════════════════════════════
///
/// Genau das stand hier vorher, und es war still kaputt: Fünf Länder haben
/// keine Einzeldatei (FR, NO, XK, TW, GQ — sie fallen auf die Weltkarte
/// zurück, was für sie reicht). Der Ladeversuch scheiterte bei jedem von
/// ihnen, und obwohl der Fehler gefangen wird, meldet ihn die Flutter-
/// Asset-Schicht trotzdem: im Testlauf als fehlgeschlagener Test, im Betrieb
/// als Fehlerausgabe. Beides für einen Fall, der ganz normal ist.
///
/// Dazu kommt, dass [rootBundle] ein zwischenspeichernder Bundle ist: Der
/// gescheiterte Ladeversuch bleibt als gescheitertes Future im
/// Zwischenspeicher und wird bei jedem weiteren Versuch erneut gemeldet.
///
/// Das Verzeichnis zu lesen beantwortet die Frage einmal und richtig.
Future<Set<String>>? _einzelDateien;

Future<Set<String>> _verfuegbareEinzelDateien() => _einzelDateien ??= () async {
      try {
        final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        return manifest
            .listAssets()
            .where((p) => p.startsWith('assets/geo/') && p.endsWith('.json'))
            .map((p) => p.substring('assets/geo/'.length, p.length - 5))
            .toSet();
      } catch (e) {
        // Ohne Verzeichnis bleibt es bei der Weltkarte — gröber, aber heil.
        debugPrint('[Geo] Asset-Verzeichnis nicht lesbar: $e');
        return <String>{};
      }
    }();

/// Schritt 2: Einzeldateien für konkrete Quiz-Länder nachladen (höhere Qualität)
/// Wird nach ladeGeoRinge() für nur die benötigten ISOs aufgerufen.
Future<void> ladeFeineUmrisse(
    Map<String, List<List<Offset>>> rings, Iterable<String> isos) async {
  final vorhanden = await _verfuegbareEinzelDateien();
  await Future.wait(isos.where(vorhanden.contains).map((iso2) async {
    try {
      final raw = await rootBundle.loadString('assets/geo/$iso2.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final features = json['features'] as List;
      if (features.isEmpty) return;
      final geo = features[0]['geometry'] as Map<String, dynamic>;
      final type = geo['type'] as String;
      final coords = geo['coordinates'] as List;
      final rs = <List<Offset>>[];
      if (type == 'Polygon') {
        rs.add(_ring(coords[0] as List));
      } else if (type == 'MultiPolygon') {
        for (final poly in coords) {
          rs.add(_ring((poly as List)[0] as List));
        }
      }
      if (rs.isNotEmpty) rings[iso2] = _nachbearbeiteRinge(iso2, rs);
    } catch (_) {
      // Kein Einzelfile für $iso2 → ne_50m-Fallback bleibt
    }
  }));
}

List<Offset> _ring(List coords) =>
    coords.map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())).toList();

// Standard-Schwelle 1% des größten Rings: entfernt Kartografie-Rauschen
// (Einzelpunkt-Artefakte, Mini-Riffe, winzige Nebeninseln) und — in
// Kombination mit dem Umriss-Ausschluss kleiner/unmarkanter Länder
// (kUmrissAusschluss in alle_laender.dart) — auch die vielen kleinen
// Nebeninseln "normaler" Länder (z.B. Italiens winzige Mittelmeerinseln
// abseits von Sizilien/Sardinien). Für Archipel-/Inselstaaten wie Malediven,
// Kiribati, Griechenland, Japan etc. wird stattdessen die gelockerte 0,5%-
// Schwelle übergeben (siehe kInselLaenderBehalten in _nachbearbeiteRinge),
// da dort jede Insel zur erkennbaren Form dazugehört und es kein einzelnes
// "Festland" gibt.
List<List<Offset>> _filterRings(List<List<Offset>> rs, {double minFlaechenAnteil = 0.01}) {
  if (rs.length <= 1) return rs;
  double bboxArea(List<Offset> r) {
    double minX = r[0].dx, maxX = r[0].dx, minY = r[0].dy, maxY = r[0].dy;
    for (final p in r) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return (maxX - minX) * (maxY - minY);
  }
  final areas = rs.map(bboxArea).toList();
  final maxA = areas.reduce(max);
  return [
    for (var i = 0; i < rs.length; i++)
      if (areas[i] >= maxA * minFlaechenAnteil) rs[i],
  ];
}

/// Lambert-azimutale FLÄCHENTREUE Projektion, zentriert auf den Schwerpunkt
/// der übergebenen Ringe.
///
/// Bewusst nicht die Mercator-Projektion aus [_UmrissPainter]: Mercator
/// streckt Flächen mit dem Quadrat des Breitengrad-Kosinus — Grönland
/// erschiene dort etwa so groß wie Afrika, obwohl es vierzehnmal kleiner ist.
/// Für einen Modus, dessen ganze Aussage im Größenverhältnis liegt, ist das
/// die eine Sache, die nicht schiefgehen darf.
///
/// Die azimutale Variante hält zusätzlich die Form nahe am gewohnten
/// Kartenbild. Eine zylindrische flächentreue Projektion wäre ebenso
/// flächentreu, würde die Länder aber je nach Breitengrad unterschiedlich
/// stark platt drücken — zwei Länder nebeneinander sähen dann verschieden
/// verzerrt aus.
List<List<Offset>> laeaProjektion(List<List<Offset>> ringe) {
  if (ringe.isEmpty) return const [];
  double sx = 0, sy = 0;
  var n = 0;
  for (final r in ringe) {
    for (final p in r) {
      sx += p.dx;
      sy += p.dy;
      n++;
    }
  }
  if (n == 0) return const [];
  final lam0 = sx / n * pi / 180;
  final phi0 = sy / n * pi / 180;
  final sinPhi0 = sin(phi0), cosPhi0 = cos(phi0);

  return ringe
      .map((r) => r.map((p) {
            final lam = p.dx * pi / 180, phi = p.dy * pi / 180;
            final dLam = lam - lam0;
            final cosC =
                sinPhi0 * sin(phi) + cosPhi0 * cos(phi) * cos(dLam);
            // Am Gegenpol ist die Projektion nicht definiert. Bei einem
            // einzelnen Land, das um seinen eigenen Schwerpunkt projiziert
            // wird, kann das nicht eintreten — der Schutz kostet nichts.
            final k = sqrt(2 / max(1 + cosC, 1e-9));
            return Offset(
              k * cos(phi) * sin(dLam),
              // Norden zeigt in Bildschirmkoordinaten nach unten.
              -k * (cosPhi0 * sin(phi) - sinPhi0 * cos(phi) * cos(dLam)),
            );
          }).toList())
      .toList();
}

Rect? ringeBbox(List<List<Offset>> ringe) {
  double minX = double.infinity, maxX = double.negativeInfinity;
  double minY = double.infinity, maxY = double.negativeInfinity;
  for (final r in ringe) {
    for (final p in r) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
  }
  if (minX > maxX || minY > maxY) return null;
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}
