import 'dart:math';

import 'package:flutter/material.dart';

import '../services/geo_umrisse.dart';
import '../services/size_it_up.dart';

/// Die Bühne von "Size It Up": links Land A in fester Größe, rechts Land B in
/// der Größe, die der Spieler einstellt.
///
/// ══ WAS HIER ZU SEHEN IST ══════════════════════════════════════════════════
///
/// Beide Umrisse stehen auf einer gemeinsamen Grundlinie — der
/// Größenunterschied ist damit direkt ablesbar, ohne dass das Auge zwischen
/// zwei Mittelachsen hin- und herrechnen muss.
///
/// Nach dem Bestätigen fährt B auf seine wahre Größe, und der Tipp bleibt als
/// gedämpfter Umriss stehen. KEINE gestrichelte Linie, obwohl das naheliegt:
/// Eine Küstenlinie hat hunderte Stützpunkte, und ein Strichmuster darauf
/// wird zu Rauschen statt zu einer erkennbaren Kontur — besonders bei einem
/// kleinen B. Eine durchgezogene graue Linie mit sehr leichter Füllung bleibt
/// auch bei zwanzig Pixeln Kantenlänge als Form lesbar.
///
/// ══ MASSE ══════════════════════════════════════════════════════════════════
///
/// Leitgröße ist die Zeichenfläche; Ländernamen, Innenabstand und Randstärken
/// sind Anteile davon. Gerechnet wird die Bühne in [buehneMasse] — die
/// Begründung steht dort.

/// Innenabstand der Zeichenfläche.
const double _kPadAnteil = 0.04;

/// Schriftgröße der Ländernamen, als Anteil der kürzeren Kante.
const double _kNameAnteil = 0.058;

/// Randstärke der Umrisse, als Anteil der kürzeren Kante.
const double _kRandAnteil = 0.007;

/// Land A: der Bezug. Zurückgenommenes Grün — es steht da und verändert sich
/// nicht, die Aufmerksamkeit gehört B.
const Color cBuehneA = Color(0xFF9ACD9A);

/// Land B: die Antwort, im Akzentgrün der App.
const Color cBuehneB = Color(0xFF4A9E4A);

const Color cBuehneRand = Color(0xFF1A1A1A);

/// Der stehengebliebene Tipp nach der Auflösung.
const Color cBuehneTippRand = Color(0xFF8A8A84);

class SizeItUpBuehne extends StatelessWidget {
  /// Rohe Ringe (Längen-/Breitengrad) der beiden Länder.
  final List<List<Offset>> ringeA;
  final List<List<Offset>> ringeB;

  final String nameA;
  final String nameB;

  /// Das aktuell eingestellte Verhältnis B:A.
  final double verhaeltnis;

  /// Der abgegebene Tipp — null, solange nicht bestätigt wurde. Danach bleibt
  /// er als gedämpfter Umriss stehen, während [verhaeltnis] auf die Wahrheit
  /// fährt.
  final double? tipp;

  const SizeItUpBuehne({
    super.key,
    required this.ringeA,
    required this.ringeB,
    required this.nameA,
    required this.nameB,
    required this.verhaeltnis,
    this.tipp,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: SizeItUpMaler(
          ringeA: ringeA,
          ringeB: ringeB,
          nameA: nameA,
          nameB: nameB,
          verhaeltnis: verhaeltnis,
          tipp: tipp,
        ),
      );
}

@visibleForTesting
class SizeItUpMaler extends CustomPainter {
  final List<List<Offset>> ringeA;
  final List<List<Offset>> ringeB;
  final String nameA;
  final String nameB;
  final double verhaeltnis;
  final double? tipp;

  const SizeItUpMaler({
    required this.ringeA,
    required this.ringeB,
    required this.nameA,
    required this.nameB,
    required this.verhaeltnis,
    this.tipp,
  });

  /// Die zuletzt gezeichnete Geometrie — NUR FÜR TESTS.
  ///
  /// Ein Test kann die Bühne pumpen und danach nachsehen, wie groß die beiden
  /// Umrisse tatsächlich geworden sind. Ohne das bliebe nur, die Rechnung aus
  /// [buehneMasse] ein zweites Mal im Test nachzubauen — und ein Test, der
  /// dieselbe Rechnung noch einmal aufschreibt, prüft nur sich selbst.
  static SizeItUpGezeichnet? letzteGeometrie;

  @override
  void paint(Canvas canvas, Size size) {
    final projA = laeaProjektion(ringeA);
    final projB = laeaProjektion(ringeB);
    final bboxA = ringeBbox(projA);
    final bboxB = ringeBbox(projB);
    if (bboxA == null || bboxB == null) return;

    final pad = size.shortestSide * _kPadAnteil;
    final schrift = size.shortestSide * _kNameAnteil;
    final namenHoehe = schrift * 1.5;
    final flaeche = Size(
      size.width - 2 * pad,
      size.height - 2 * pad - namenHoehe,
    );
    if (flaeche.width <= 0 || flaeche.height <= 0) return;

    final masse = buehneMasse(
      flaeche: flaeche,
      bboxA: bboxA,
      bboxB: bboxB,
      flaecheProjA: ringeFlaeche(projA),
      flaecheProjB: ringeFlaeche(projB),
    );
    if (masse.skalaA <= 0) return;

    final skalaB = masse.skalaBFuer(verhaeltnis);
    final skalaTipp = tipp == null ? null : masse.skalaBFuer(tipp!);

    // Der Platz, den B BRAUCHEN KÖNNTE — am oberen Anschlag gerechnet, damit
    // die Spalte für B nicht mit dem Regler mitwandert. Wanderte sie, sähe es
    // aus, als bewege sich auch A.
    final bSpalteBreite = bboxB.width * masse.skalaBFuer(kVerhaeltnisMax);
    final luecke = flaeche.width * kBuehneLuecke;
    final aBreite = bboxA.width * masse.skalaA;
    final gesamt = aBreite + luecke + bSpalteBreite;

    // GEMEINSAME GRUNDLINIE — beide Länder stehen auf derselben Kante.
    //
    // Eine gemeinsame MITTELLINIE war zwischendurch eingebaut, weil sie die
    // Reserve für ein großes B auf beide Seiten verteilt und die Bühne
    // dadurch gleichmäßiger wirkt. Gerendert war sie trotzdem schlechter:
    // Die Ländernamen stehen unten, und mit mittig schwebenden Umrissen
    // lösten sie sich sichtbar von ihrer Form. Die Grundlinie ist zudem das
    // vertraute Bild für einen Größenvergleich — zwei Dinge auf demselben
    // Tisch.
    //
    // Die leere Fläche über den Ländern, die dabei entsteht, ist stattdessen
    // über das Seitenverhältnis der Bühne klein gehalten (siehe
    // _kBuehneSeitenverhaeltnis im Screen).
    final grundlinie = pad + flaeche.height;
    final linkerRand = pad + (flaeche.width - gesamt) / 2;
    final randStaerke = size.shortestSide * _kRandAnteil;

    // BEIDE LINKSBÜNDIG, mit festem Abstand dazwischen.
    //
    // B mittig in seiner reservierten Spalte war der erste Entwurf und sah
    // falsch aus: Bei einem kleinen B klaffte eine Lücke zwischen den beiden
    // Ländern, als gehörten sie nicht zusammen. Links verankert wachsen sie
    // aus derselben Ecke — nach rechts und nach oben —, stehen immer dicht
    // beieinander und lassen sich damit unmittelbar vergleichen.
    final aX = linkerRand;
    final bLinks = linkerRand + aBreite + luecke;

    double bX(double skala) => bLinks;

    // Der Tipp zuerst, damit die Wahrheit darüber liegt: Ist die Wahrheit
    // kleiner, bleibt der Tipp als Umriss drumherum sichtbar; ist sie größer,
    // deckt sie ihn, und die graue Linie zeichnet seine Kante nach.
    if (skalaTipp != null) {
      _zeichne(canvas, projB, bboxB, skalaTipp, bX(skalaTipp), grundlinie,
          fuellung: cBuehneRand.withValues(alpha: 0.07),
          rand: cBuehneTippRand,
          randStaerke: randStaerke);
    }
    _zeichne(canvas, projA, bboxA, masse.skalaA, aX, grundlinie,
        fuellung: cBuehneA, rand: cBuehneRand, randStaerke: randStaerke);
    _zeichne(canvas, projB, bboxB, skalaB, bX(skalaB), grundlinie,
        fuellung: cBuehneB, rand: cBuehneRand, randStaerke: randStaerke);

    // JEDER NAME BEKOMMT SEINE EIGENE SPALTE und wird darin gekürzt. Ohne
    // diese Grenze überlappten "Deutschland" und "Frankreich", sobald B klein
    // genug war, dass die beiden Mitten nah beieinander lagen — zwei
    // zentrierte Texte mit halber Bildschirmbreite als Grenze gehen
    // zwangsläufig ineinander.
    final nameOben = grundlinie + schrift * 0.35;
    _name(canvas, nameA, aX + aBreite / 2, nameOben, schrift,
        bLinks - aX);
    // Der Name sitzt unter der AKTUELLEN Mitte von B, nicht unter der Mitte
    // der reservierten Spalte: Sonst stünde er bei einem kleinen B weit
    // rechts daneben.
    _name(canvas, nameB, bLinks + bboxB.width * skalaB / 2, nameOben, schrift,
        size.width - bLinks);

    letzteGeometrie = SizeItUpGezeichnet(
      aKante: max(bboxA.width, bboxA.height) * masse.skalaA,
      bKante: max(bboxB.width, bboxB.height) * skalaB,
      aFlaeche: ringeFlaeche(projA) * masse.skalaA * masse.skalaA,
      bFlaeche: ringeFlaeche(projB) * skalaB * skalaB,
      aRect: Rect.fromLTWH(aX, grundlinie - bboxA.height * masse.skalaA,
          aBreite, bboxA.height * masse.skalaA),
      bRect: Rect.fromLTWH(bX(skalaB), grundlinie - bboxB.height * skalaB,
          bboxB.width * skalaB, bboxB.height * skalaB),
      buehne: Rect.fromLTWH(pad, pad, flaeche.width, flaeche.height),
      gedeckelt: masse.bGedeckelt,
    );
  }

  /// Zeichnet [ringe] so, dass die linke Kante auf [x] und die untere Kante
  /// auf [grundlinie] liegt.
  void _zeichne(
    Canvas canvas,
    List<List<Offset>> ringe,
    Rect bbox,
    double skala,
    double x,
    double grundlinie, {
    required Color fuellung,
    required Color rand,
    required double randStaerke,
  }) {
    final pfad = Path();
    for (final r in ringe) {
      if (r.length < 3) continue;
      for (var i = 0; i < r.length; i++) {
        final p = Offset(
          (r[i].dx - bbox.left) * skala + x,
          (r[i].dy - bbox.bottom) * skala + grundlinie,
        );
        if (i == 0) {
          pfad.moveTo(p.dx, p.dy);
        } else {
          pfad.lineTo(p.dx, p.dy);
        }
      }
      pfad.close();
    }
    canvas.drawPath(
        pfad,
        Paint()
          ..color = fuellung
          ..style = PaintingStyle.fill
          ..isAntiAlias = true);
    canvas.drawPath(
        pfad,
        Paint()
          ..color = rand
          ..style = PaintingStyle.stroke
          // Bei einem winzigen B würde die volle Randstärke die Fläche
          // überdecken und aus der Form einen Klecks machen.
          ..strokeWidth = min(randStaerke, max(bbox.width, bbox.height) * skala / 8)
          ..isAntiAlias = true);
  }

  void _name(Canvas canvas, String text, double mitteX, double oben,
      double schrift, double maxBreite) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: schrift,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1A1A1A),
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxBreite);
    tp.paint(canvas, Offset(mitteX - tp.width / 2, oben));
  }

  @override
  bool shouldRepaint(covariant SizeItUpMaler o) =>
      o.ringeA != ringeA ||
      o.ringeB != ringeB ||
      o.verhaeltnis != verhaeltnis ||
      o.tipp != tipp ||
      o.nameA != nameA ||
      o.nameB != nameB;
}

/// Was tatsächlich auf der Bühne gelandet ist — das Messprotokoll für Tests.
@visibleForTesting
class SizeItUpGezeichnet {
  final double aKante, bKante;
  final double aFlaeche, bFlaeche;
  final Rect aRect, bRect, buehne;
  final bool gedeckelt;

  const SizeItUpGezeichnet({
    required this.aKante,
    required this.bKante,
    required this.aFlaeche,
    required this.bFlaeche,
    required this.aRect,
    required this.bRect,
    required this.buehne,
    required this.gedeckelt,
  });

  /// Das Flächenverhältnis, das ein Spieler tatsächlich SIEHT.
  double get sichtbaresVerhaeltnis => aFlaeche <= 0 ? 0 : bFlaeche / aFlaeche;
}
