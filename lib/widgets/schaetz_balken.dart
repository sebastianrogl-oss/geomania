import 'dart:math';

import 'package:flutter/material.dart';

// ── Der Schätz-Balken ────────────────────────────────────────────────────────
//
// Eine Spur mit einem Griff, einer Skala und — nach dem Bestätigen — der
// sichtbaren Strecke zwischen Tipp und Wahrheit.
//
// HERAUSGELÖST AUS station_quiz_screen.dart, wo er als Rang-Balken für den
// Modus "Länder-Ranking" entstand. Er wird jetzt auch beim grossen Schätzen
// gebraucht, und zwar mit derselben Auflösungs-Animation. Zwei Fassungen
// derselben Mechanik wären zwei Stellen, an denen Griff, Skala und Pflock
// auseinanderlaufen könnten.
//
// Der Unterschied zwischen beiden Verwendungen ist allein die ACHSE: Beim
// Ranking sind es Plätze 1 bis n, beim Schätzen ein stufenloser Wertebereich.
// Deshalb rechnet der Balken hier durchgehend in ANTEILEN von 0 bis 1 — wer
// ihn benutzt, rechnet seine eigene Einheit davor um. Beim Schätzen macht das
// die Skala (SkalaService), die auch schon den Regler bedient; beim Ranking
// ist es eine Division.
//
// Maße: Leitgröße ist die Höhe der Griffscheibe; Spurhöhe, Skalenstriche und
// Abstände sind Anteile davon.
//
// ══ FARBEN: GRÜN IST DER SPIELER, TINTE IST DIE WAHRHEIT ══════════════════
//
// Vorher sprach die Auflösung in fünf Farben zugleich: grüner Griff, der
// orange wurde, eine rote Strecke, ein grüner Pflock — und darunter eine
// Punktzahl, die je nach Ergebnis zwischen fünf weiteren Tönen wechselte.
// Jetzt gibt es genau zwei Rollen:
//  - GRÜN (Akzentgrün der App) ist, was der Spieler eingestellt hat. Der
//    Griff BLEIBT nach dem Bestätigen stehen, wo er war — er ist der Tipp.
//  - TINTE (das Schwarz der App) ist die Wahrheit: eine schmale Marke, die
//    aus dem Griff heraus zum richtigen Wert fährt. Die Strecke dazwischen
//    liegt als Tinte mit wenig Deckkraft auf der Spur.
// Bei Size It Up passt das zum Bild darüber: Dort steht der Tipp ebenfalls
// grün, die Wahrheit kommt grau-dunkel dazu.
//
// Die Skala ist zurückgenommen: nur noch die betonten Striche, kurz und hell.
// Die Fahrt federt nicht mehr nach, sie läuft weich aus.

/// Leitgröße: Durchmesser des Griffs. Zugleich die Mindest-Tippfläche in der
/// Höhe — gezogen wird ohnehin auf der ganzen Balkenbreite.
const double kGriffGroesse = 30.0;

/// Höhe der Spur, auf der der Griff läuft.
const double kSpurHoehe = kGriffGroesse * 0.27;

/// Gesamthöhe des Balkenbereichs: Griff plus Platz für die Skalenstriche
/// darunter.
const double kBalkenHoehe = kGriffGroesse * 1.6;

/// Länge der Skalenstriche. Nur die betonten werden gezeichnet — die
/// kurzen Zwischenstriche machten aus der Spur ein Lineal und zogen mehr
/// Blick auf sich als der Griff.
const double kStrichLang = kGriffGroesse * 0.2;

const double kGriffRand = 2.5;

/// Wahrheits-Marke: schmaler senkrechter Balken.
const double kWahrheitBreite = kGriffGroesse * 0.2;
const double kWahrheitHoehe = kGriffGroesse * 0.95;

const Color kBalkenRahmen = Color(0xFF1A1A1A);
const Color kBalkenSpur = Color(0xFFE2E1DA);
const Color kBalkenStrich = Color(0xFFCFCEC6);

/// Der Spieler: Akzentgrün.
const Color kBalkenGewaehlt = Color(0xFF4A9E4A);

/// Die Wahrheit: Tinte.
const Color kBalkenEcht = Color(0xFF1A1A1A);

/// Die Strecke zwischen Tipp und Wahrheit: Tinte mit wenig Deckkraft.
const Color kBalkenAbstand = Color(0x381A1A1A);

/// Dauer der Auflösungs-Fahrt. Gemeinsam für alle Verwendungen, damit sich
/// der Moment in der ganzen App gleich anfühlt.
const Duration kFahrtDauer = Duration(milliseconds: 700);

/// Kurve der Auflösungs-Fahrt: weich auslaufend, ohne Nachfedern.
const Curve kFahrtKurve = Curves.easeOutCubic;

/// Eine Marke auf der Skala.
///
/// [anteil] von 0 bis 1, [lang] für die betonten Striche — dieselbe
/// Gliederung wie auf einem Lineal.
class BalkenMarke {
  final double anteil;
  final bool lang;

  const BalkenMarke(this.anteil, {this.lang = false});
}

/// Rasterschritt der Skalenstriche auf einer ganzzahligen Achse.
///
/// KEINE Dichte, sondern eine SKALA zur Orientierung: Bei 197 Rangplätzen auf
/// einem 320-px-Schirm läge ein Strich je Platz 1,4 px vom nächsten entfernt —
/// eine graue Fläche ohne Aussage. Der Schritt wächst deshalb mit der
/// Feldgrösse, damit nie mehr als rund 40 Striche entstehen.
int rasterSchritt(int gesamt) {
  for (final s in [1, 2, 5, 10, 20, 25]) {
    if (gesamt / s <= 40) return s;
  }
  return 50;
}

/// Marken für eine ganzzahlige Achse von 1 bis [gesamt] — die Skala des
/// Rang-Balkens.
List<BalkenMarke> markenFuerRaenge(int gesamt) {
  final schritt = rasterSchritt(gesamt);
  final marken = <BalkenMarke>[];
  for (var r = 1; r <= gesamt; r += schritt) {
    final anteil = gesamt <= 1 ? 0.0 : (r - 1) / (gesamt - 1);
    marken.add(BalkenMarke(anteil, lang: ((r - 1) ~/ schritt) % 5 == 0));
  }
  return marken;
}

/// Gleichmässig verteilte Marken für eine stufenlose Achse.
///
/// [abschnitte] Zwischenräume, also [abschnitte] + 1 Striche; jeder fünfte
/// wird lang. Für Skalen, hinter denen keine abzählbaren Stufen stehen — beim
/// Schätzen etwa Einwohnerzahlen oder Prozentwerte.
List<BalkenMarke> markenGleichmaessig(int abschnitte) => [
      for (var i = 0; i <= abschnitte; i++)
        BalkenMarke(i / abschnitte, lang: i % 5 == 0),
    ];

/// Die Spur mit Griff, Skala und Auflösung.
///
/// Der Griff wird über [anteil] von aussen gesetzt, nicht intern gehalten:
/// Nach dem Bestätigen fährt eine Animation ihn auf den echten Wert, und
/// dieselbe Eigenschaft muss dann die Position bestimmen wie vorher der
/// Finger.
class SchaetzBalken extends StatelessWidget {
  /// Aktuelle Position des Griffs, 0 bis 1. Als double, damit die Animation
  /// weich läuft statt in Stufen zu springen.
  final double anteil;

  /// Der abgegebene Tipp. Null, solange nicht bestätigt wurde.
  final double? geraten;

  /// Der echte Wert. Null, solange nicht bestätigt wurde.
  final double? echt;

  /// Die Skalenstriche.
  final List<BalkenMarke> marken;

  /// Null sperrt die Bedienung (nach dem Bestätigen).
  final ValueChanged<double>? onZiehen;

  const SchaetzBalken({
    super.key,
    required this.anteil,
    required this.marken,
    required this.onZiehen,
    this.geraten,
    this.echt,
  });

  /// Anteil an einer Berührungsstelle.
  ///
  /// Die Breite kommt aus dem eigenen RenderBox statt aus einem LayoutBuilder:
  /// Beim Ranking steckt der ganze Fragen-Inhalt in einem IntrinsicHeight, und
  /// ein LayoutBuilder kann dort keine intrinsische Höhe melden — er wirft
  /// "LayoutBuilder does not support returning intrinsic dimensions". Zum
  /// Zeitpunkt einer Berührung ist das Layout ohnehin fertig, die Grösse steht
  /// also fest.
  double _ausX(BuildContext context, double x) {
    final breite = (context.findRenderObject() as RenderBox?)?.size.width ?? 0;
    final rand = kGriffGroesse / 2;
    final nutz = (breite - 2 * rand).clamp(1.0, double.infinity);
    return ((x - rand) / nutz).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Antippen springt hin, Ziehen folgt dem Finger. Beides über dieselbe
      // Umrechnung, damit ein Tipp und ein Zug an derselben Stelle denselben
      // Wert ergeben.
      onTapDown: onZiehen == null
          ? null
          : (d) => onZiehen!(_ausX(context, d.localPosition.dx)),
      onHorizontalDragUpdate: onZiehen == null
          ? null
          : (d) => onZiehen!(_ausX(context, d.localPosition.dx)),
      child: SizedBox(
        height: kBalkenHoehe,
        width: double.infinity,
        child: CustomPaint(
          painter: _BalkenMaler(
            anteil: anteil,
            geraten: geraten,
            echt: echt,
            marken: marken,
          ),
        ),
      ),
    );
  }
}

class _BalkenMaler extends CustomPainter {
  final double anteil;
  final double? geraten;
  final double? echt;
  final List<BalkenMarke> marken;

  _BalkenMaler({
    required this.anteil,
    required this.geraten,
    required this.echt,
    required this.marken,
  });

  /// Bildpunkt eines Anteils. Die Spur lässt links und rechts je einen halben
  /// Griff Rand, damit der Griff an den Enden nicht abgeschnitten wird.
  double _zuX(double a, double breite) {
    final rand = kGriffGroesse / 2;
    return rand + a.clamp(0.0, 1.0) * (breite - 2 * rand);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final mitteY = kGriffGroesse / 2;
    double zuX(double a) => _zuX(a, size.width);
    final links = zuX(0);
    final rechts = zuX(1);

    // ── Spur ────────────────────────────────────────────────────────────
    final spur = Rect.fromLTRB(
        links, mitteY - kSpurHoehe / 2, rechts, mitteY + kSpurHoehe / 2);
    final radius = Radius.circular(kSpurHoehe / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(spur, radius),
      Paint()..color = kBalkenSpur,
    );

    // ── Skala: nur die betonten Striche ──────────────────────────────────
    final strich = Paint()
      ..color = kBalkenStrich
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final m in marken) {
      if (!m.lang) continue;
      final x = zuX(m.anteil);
      canvas.drawLine(
        Offset(x, mitteY + kGriffGroesse / 2 + 4),
        Offset(x, mitteY + kGriffGroesse / 2 + 4 + kStrichLang),
        strich,
      );
    }

    final aufgeloest = geraten != null && echt != null;
    // Der Griff ist der Spieler: Vor dem Bestätigen folgt er dem Finger,
    // danach bleibt er auf dem Tipp stehen. Gefahren wird nur noch die
    // Wahrheits-Marke ([anteil] trägt nach dem Bestätigen die Fahrt).
    final griffX = aufgeloest ? zuX(geraten!) : zuX(anteil);

    // ── Strecke zwischen Tipp und (fahrender) Wahrheit ──────────────────
    if (aufgeloest) {
      final w = zuX(anteil);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(min(griffX, w), mitteY - kSpurHoehe / 2,
              max(griffX, w), mitteY + kSpurHoehe / 2),
          radius,
        ),
        Paint()..color = kBalkenAbstand,
      );
    }

    // ── Griff: grün, Tintenrand, harter Schatten — der 3D-Stil der App ──
    canvas.drawCircle(
      Offset(griffX, mitteY + 3),
      kGriffGroesse / 2,
      Paint()..color = kBalkenRahmen,
    );
    canvas.drawCircle(
      Offset(griffX, mitteY),
      kGriffGroesse / 2,
      Paint()..color = kBalkenRahmen,
    );
    canvas.drawCircle(
      Offset(griffX, mitteY),
      kGriffGroesse / 2 - kGriffRand,
      Paint()..color = kBalkenGewaehlt,
    );

    // ── Wahrheit: schmale Tintenmarke, obenauf ──────────────────────────
    //
    // Mit hellem Saum: Sie startet IM Griff und fährt aus ihm heraus — ohne
    // Saum verschwände sie in dessen Tintenrand, solange beide sich decken.
    if (aufgeloest) {
      final marke = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(zuX(anteil), mitteY),
            width: kWahrheitBreite,
            height: kWahrheitHoehe),
        Radius.circular(kWahrheitBreite / 2),
      );
      canvas.drawRRect(
          marke.inflate(1.5), Paint()..color = const Color(0xFFF5F4F0));
      canvas.drawRRect(marke, Paint()..color = kBalkenEcht);
    }
  }

  @override
  bool shouldRepaint(_BalkenMaler alt) =>
      alt.anteil != anteil ||
      alt.geraten != geraten ||
      alt.echt != echt ||
      alt.marken != marken;
}
