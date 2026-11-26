import 'dart:math';

import 'package:flutter/material.dart';

import '../services/geo_umrisse.dart';
import '../services/size_it_up.dart';

/// Die Bühne von "Size It Up": links Land A, rechts Land B, beide gemeinsam
/// in die Fläche eingepasst.
///
/// ══ WAS HIER ZU SEHEN IST ══════════════════════════════════════════════════
///
/// Beide Umrisse stehen auf einer gemeinsamen Grundlinie — der
/// Größenunterschied ist damit direkt ablesbar, ohne dass das Auge zwischen
/// zwei Mittelachsen hin- und herrechnen muss. Das Paar teilt sich den Platz:
/// Wächst B, rückt A optisch zurück, und umgekehrt. Das Verhältnis der beiden
/// Flächen ist dabei immer exakt das eingestellte (siehe [buehneMasse]).
///
/// Zwei waagerechte Linien geben dem Auge eine Messlatte:
///  - GESTRICHELT, exakt an der Oberkante von A (dem Bezug). Sie wandert mit
///    der gemeinsamen Skalierung mit: Wie weit ragt B über A hinaus, wie weit
///    bleibt es darunter?
///  - DURCHGEZOGEN, etwas dunkler, an der Grundlinie, auf der beide Umrisse
///    mit ihrer Unterkante stehen. Beide wachsen von hier nach oben.
///
/// Flächen OHNE Kontur. Ein dunkler Rand machte kleine Länder zu dunklen
/// Klecksen und ließ zwei gleich große Flächen verschieden groß wirken (der
/// Rand zählt optisch mit, wächst aber nicht mit). Die beiden Grüntöne
/// trennen A und B auch ohne Linie.
///
/// Nach dem Bestätigen bleibt der grüne Tipp stehen, und die Wahrheit fährt
/// als halbdurchsichtige graue Fläche darüber auf ihre Größe. Die Kante der
/// Wahrheit ist eine durchgezogene Linie, KEIN Strichmuster: Eine
/// Küstenlinie hat hunderte Stützpunkte, und ein Strichmuster darauf wird zu
/// Rauschen statt zu einer erkennbaren Kontur.
///
/// ══ MASSE ══════════════════════════════════════════════════════════════════
///
/// Leitgröße ist die Zeichenfläche; Ländernamen, Innenabstand, Linie und
/// Randstärke sind Anteile ihrer kürzeren Kante. Gerechnet wird die Bühne in
/// [buehneMasse] — die Begründung steht dort.

/// Innenabstand der Zeichenfläche. Knapp — der Platz gehört den Umrissen.
const double _kPadAnteil = 0.02;

/// Schriftgröße der Ländernamen, als Anteil der BÜHNENBREITE.
///
/// Früher hing sie an der kürzeren Kante. Seit die Bühne den ganzen freien
/// Platz nimmt, ist das auf einem Handy die Breite statt einer festen Höhe
/// von 262 — die Namen wuchsen dadurch von 15 auf 24 Pixel und drängten sich
/// vor die Umrisse. Über die Breite bleiben sie bei rund 15 Pixeln; die
/// Grenzen halten sie auf sehr kleinen und sehr großen Schirmen lesbar.
const double _kNameAnteil = 0.038;
const double _kNameMin = 12;
const double _kNameMax = 20;

/// Randstärke der grauen Wahrheit bei der Auflösung.
const double _kWahrheitRandAnteil = 0.007;

/// Die gestrichelte Oberlinie: Strich- und Lückenlänge, Stärke. Die Stärke
/// gilt auch für die Grundlinie.
const double _kLinieStrichAnteil = 0.022;
const double _kLinieLueckeAnteil = 0.016;
const double _kLinieStaerkeAnteil = 0.004;

/// Land A: der Bezug. Zurückgenommenes Grün — die Aufmerksamkeit gehört B.
const Color cBuehneA = Color(0xFF9ACD9A);

/// Land B: die Antwort, im Akzentgrün der App.
const Color cBuehneB = Color(0xFF4A9E4A);

/// Die Wahrheit bei der Auflösung: halbdurchsichtige graue Fläche, damit der
/// grüne Tipp darunter erkennbar bleibt, und ein kräftigerer grauer Rand.
const Color cBuehneWahrheit = Color(0x806E6E68);
const Color cBuehneWahrheitRand = Color(0xFF5E5E58);

/// Die Oberlinie — dezent, sie soll ordnen, nicht auffallen.
const Color cBuehneLinie = Color(0x381A1A1A);

/// Die Grundlinie — durchgezogen und etwas dunkler als die Oberlinie: Sie
/// ist der Boden, auf dem beide stehen, die Oberlinie nur ein Hinweis.
const Color cBuehneGrundlinie = Color(0x701A1A1A);

class SizeItUpBuehne extends StatelessWidget {
  /// Rohe Ringe (Längen-/Breitengrad) der beiden Länder.
  final List<List<Offset>> ringeA;
  final List<List<Offset>> ringeB;

  final String nameA;
  final String nameB;

  /// Das eingestellte Verhältnis B:A — der ECHTE Reglerwert; bei der
  /// Auflösung die fahrende Wahrheit. Die Dämpfung der Anzeige wendet die
  /// Bühne selbst an.
  final double verhaeltnis;

  /// Der abgegebene Tipp — null, solange nicht bestätigt wurde. Danach bleibt
  /// er als grüner Umriss stehen, während [verhaeltnis] als graue Wahrheit
  /// darüber auf ihre Größe fährt.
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

    final kante = size.shortestSide;
    final pad = kante * _kPadAnteil;
    final schrift =
        (size.width * _kNameAnteil).clamp(_kNameMin, _kNameMax).toDouble();
    final namenHoehe = schrift * 1.5;
    // Oben und unten je eine Linienstärke Platz: Die Oberlinie liegt mit
    // ihrer Unterkante auf A und darf nicht aus der Bühne ragen, wenn A die
    // Oberkante erreicht; die Grundlinie liegt unter den Umrissen.
    final linieStaerke = kante * _kLinieStaerkeAnteil;
    final oben = pad + linieStaerke;
    final flaeche = Size(
      size.width - 2 * pad,
      size.height - oben - linieStaerke - pad - namenHoehe,
    );
    if (flaeche.width <= 0 || flaeche.height <= 0) return;

    final masse = buehneMasse(
      flaeche: flaeche,
      bboxA: bboxA,
      bboxB: bboxB,
      flaecheProjA: ringeFlaeche(projA),
      flaecheProjB: ringeFlaeche(projB),
      verhaeltnis: verhaeltnis,
      tipp: tipp,
    );
    if (masse.skalaA <= 0) return;

    final skalaA = masse.skalaA;
    final skalaB = masse.skalaB;
    final skalaTipp = masse.skalaTipp;

    final aBreite = bboxA.width * skalaA;
    final aHoehe = bboxA.height * skalaA;
    final bBreite = bboxB.width * skalaB;
    final bHoehe = bboxB.height * skalaB;
    final tippBreite = bboxB.width * (skalaTipp ?? 0);
    final tippHoehe = bboxB.height * (skalaTipp ?? 0);
    // Die Spalte für B ist so breit wie das breitere der beiden B (Wahrheit
    // oder Tipp) — genau die Breite, auf die [buehneMasse] eingepasst hat.
    final bSpalte = max(bBreite, tippBreite);
    final luecke = flaeche.width * kBuehneLuecke;
    final gesamt = aBreite + luecke + bSpalte;

    // GEMEINSAME GRUNDLINIE — beide Länder stehen auf derselben Kante.
    //
    // Eine gemeinsame MITTELLINIE war zwischendurch eingebaut. Gerendert war
    // sie schlechter: Die Ländernamen stehen unten, und mit mittig
    // schwebenden Umrissen lösten sie sich sichtbar von ihrer Form. Die
    // Grundlinie ist zudem das vertraute Bild für einen Größenvergleich —
    // zwei Dinge auf demselben Tisch.
    final grundlinie = oben + flaeche.height;

    // Das Paar steht waagerecht mittig. Beide linksbündig mit festem Abstand
    // dazwischen: So wachsen sie aus derselben Ecke und stehen immer dicht
    // beieinander, statt dass bei einem kleinen B eine Lücke klafft.
    final aX = pad + (flaeche.width - gesamt) / 2;
    final bX = aX + aBreite + luecke;

    // DIE OBERLINIE sitzt EXAKT an der Oberkante von A, dem Bezug: ihre
    // Unterkante liegt auf dem obersten Punkt des Umrisses. Nicht am
    // höheren der beiden Länder und mit keinem Abstand. Sie hängt an
    // derselben Geometrie wie A und atmet deshalb stetig mit — kein eigener
    // Zustand, keine eigene Animation. Ist B höher, ragt es über die Linie
    // hinaus; gezeichnet wird sie zuerst, damit B sie dabei überdeckt, statt
    // von ihr durchgestrichen zu werden.
    final linieY = grundlinie - aHoehe;
    _strichlinie(canvas, pad, size.width - pad, linieY - linieStaerke / 2,
        kante, linieStaerke);

    // DIE GRUNDLINIE, durchgezogen: ihre Oberkante ist die Unterkante beider
    // Umrisse.
    canvas.drawLine(
        Offset(pad, grundlinie + linieStaerke / 2),
        Offset(size.width - pad, grundlinie + linieStaerke / 2),
        Paint()
          ..color = cBuehneGrundlinie
          ..strokeWidth = linieStaerke
          ..isAntiAlias = true);

    canvas.drawPath(
        _pfad(projA, bboxA, skalaA, aX, grundlinie), _fuellung(cBuehneA));

    if (skalaTipp == null) {
      // Während des Spiels: B in Grün, auf dem eingestellten Verhältnis.
      canvas.drawPath(
          _pfad(projB, bboxB, skalaB, bX, grundlinie), _fuellung(cBuehneB));
    } else {
      // AUFLÖSUNG. Grün bleibt, was der Spieler eingestellt hat — derselbe
      // Umriss in derselben Farbe wie eben, er steht einfach still. Darüber
      // fährt die Wahrheit in Grau auf ihre Größe.
      //
      // Das Grau ist HALBDURCHSICHTIG mit kräftigem Rand: Ist die Wahrheit
      // kleiner, liegt sie auf dem Grün, und das Grün scheint gedämpft durch
      // — beide Formen bleiben erkennbar. Ist sie größer, ragt sie als graue
      // Fläche über das Grün hinaus, und der Rand zeichnet ihre Kante. Eine
      // deckende Fläche hätte den Tipp im ersten Fall ganz verschluckt.
      canvas.drawPath(_pfad(projB, bboxB, skalaTipp, bX, grundlinie),
          _fuellung(cBuehneB));
      final wahrheit = _pfad(projB, bboxB, skalaB, bX, grundlinie);
      canvas.drawPath(wahrheit, _fuellung(cBuehneWahrheit));
      canvas.drawPath(
          wahrheit,
          Paint()
            ..color = cBuehneWahrheitRand
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            // Bei einer winzigen Wahrheit würde die volle Randstärke die
            // Fläche überdecken und aus der Form einen Klecks machen.
            ..strokeWidth =
                min(kante * _kWahrheitRandAnteil, max(bBreite, bHoehe) / 8)
            ..isAntiAlias = true);
    }

    // Der Name von B steht unter der Mitte der B-Spalte — nach der Auflösung
    // also unter dem größeren der beiden Umrisse, nicht unter dem fahrenden.
    _namen(canvas, size, pad, schrift,
        grundlinie + linieStaerke + schrift * 0.35,
        mitteA: aX + aBreite / 2, mitteB: bX + bSpalte / 2);

    letzteGeometrie = SizeItUpGezeichnet(
      aFlaeche: ringeFlaeche(projA) * skalaA * skalaA,
      bFlaeche: ringeFlaeche(projB) * skalaB * skalaB,
      aRect: Rect.fromLTWH(aX, grundlinie - aHoehe, aBreite, aHoehe),
      bRect: Rect.fromLTWH(bX, grundlinie - bHoehe, bBreite, bHoehe),
      tippRect: skalaTipp == null
          ? null
          : Rect.fromLTWH(bX, grundlinie - tippHoehe, tippBreite, tippHoehe),
      buehne: Offset.zero & size,
      linieY: linieY,
      grundlinieY: grundlinie,
      gedaempft: masse.gedaempft,
    );
  }

  Paint _fuellung(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  /// [ringe] als Pfad, linke Kante auf [x], untere Kante auf [grundlinie].
  Path _pfad(List<List<Offset>> ringe, Rect bbox, double skala, double x,
      double grundlinie) {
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
    return pfad;
  }

  /// Waagerechte Strichlinie über die ganze Bühnenbreite. Das Muster ist an
  /// den linken Rand gebunden — wandert die Linie, verschiebt sie sich nur
  /// senkrecht, die Striche selbst laufen nicht seitwärts.
  void _strichlinie(Canvas canvas, double x0, double x1, double y,
      double kante, double staerke) {
    final strich = kante * _kLinieStrichAnteil;
    final luecke = kante * _kLinieLueckeAnteil;
    final farbe = Paint()
      ..color = cBuehneLinie
      ..strokeWidth = staerke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    for (var x = x0; x < x1; x += strich + luecke) {
      canvas.drawLine(Offset(x, y), Offset(min(x + strich, x1), y), farbe);
    }
  }

  /// Die beiden Ländernamen unter ihren Umrissen.
  ///
  /// Jeder steht mittig unter seinem Land, solange Platz ist. Seit A
  /// mitschrumpft, ist es aber oft schmaler als sein Name, und eine feste
  /// Grenze in der Mitte der Lücke kürzte dann zu "Deutschla…", obwohl rechts
  /// genug Platz war. Jetzt WEICHEN DIE NAMEN EINANDER AUS: Überlappen sie,
  /// rückt A nach links und B nach rechts, jeweils höchstens bis an den
  /// Bühnenrand. Gekürzt wird nur, wenn beide zusammen nicht in die Breite
  /// passen — dann bekommt jeder seine Hälfte.
  void _namen(Canvas canvas, Size size, double pad, double schrift,
      double oben,
      {required double mitteA, required double mitteB}) {
    final links = pad, rechts = size.width - pad;
    final abstand = schrift * 0.6;
    final verfuegbar = rechts - links;

    TextPainter setze(String text, double maxBreite) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: schrift,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1A1A),
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: max(0.0, maxBreite));

    var tpA = setze(nameA, verfuegbar);
    var tpB = setze(nameB, verfuegbar);
    if (tpA.width + abstand + tpB.width > verfuegbar) {
      final haelfte = (verfuegbar - abstand) / 2;
      // Der kürzere Name behält seine Breite, der längere bekommt den Rest.
      if (tpA.width <= haelfte) {
        tpB = setze(nameB, verfuegbar - abstand - tpA.width);
      } else if (tpB.width <= haelfte) {
        tpA = setze(nameA, verfuegbar - abstand - tpB.width);
      } else {
        tpA = setze(nameA, haelfte);
        tpB = setze(nameB, haelfte);
      }
    }

    // Erst mittig unter dem eigenen Land, in die Bühne geklemmt.
    var xA = (mitteA - tpA.width / 2)
        .clamp(links, max(links, rechts - tpA.width))
        .toDouble();
    var xB = (mitteB - tpB.width / 2)
        .clamp(links, max(links, rechts - tpB.width))
        .toDouble();

    // Dann auseinanderschieben, falls sie sich berühren: je zur Hälfte, und
    // was eine Seite am Rand nicht schafft, übernimmt die andere.
    final ueberlapp = xA + tpA.width + abstand - xB;
    if (ueberlapp > 0) {
      final spielraumA = xA - links;
      final spielraumB = rechts - tpB.width - xB;
      var nachLinks = min(ueberlapp / 2, spielraumA);
      final nachRechts = min(ueberlapp - nachLinks, spielraumB);
      nachLinks = min(ueberlapp - nachRechts, spielraumA);
      xA -= nachLinks;
      xB += nachRechts;
    }

    tpA.paint(canvas, Offset(xA, oben));
    tpB.paint(canvas, Offset(xB, oben));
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
  final double aFlaeche, bFlaeche;
  final Rect aRect, bRect, buehne;
  final Rect? tippRect;
  /// Oberkante von A — dort liegt die gestrichelte Linie auf.
  final double linieY;

  /// Unterkante beider Umrisse — dort beginnt die durchgezogene Grundlinie.
  final double grundlinieY;
  final bool gedaempft;

  const SizeItUpGezeichnet({
    required this.aFlaeche,
    required this.bFlaeche,
    required this.aRect,
    required this.bRect,
    this.tippRect,
    required this.buehne,
    required this.linieY,
    required this.grundlinieY,
    required this.gedaempft,
  });

  /// Das Flächenverhältnis, das ein Spieler tatsächlich SIEHT.
  double get sichtbaresVerhaeltnis => aFlaeche <= 0 ? 0 : bFlaeche / aFlaeche;
}
