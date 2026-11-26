import 'dart:math';

import 'package:flutter/material.dart';

/// Die Sonne vor "TÄGLICHE CHALLENGES" — ein neuer Tag, neue Aufgaben.
///
/// Ersetzt das ⚡-Emoji, das dort im Text stand. Gezeichnet statt als Emoji
/// oder Icon-Schrift: flach, Goldgelb der App, Tintenrand — dieselbe Sprache
/// wie Coiny und die übrigen Grafiken.
///
/// Alle Maße sind Anteile von [groesse]; die Sonne lässt sich also beliebig
/// skalieren, ohne dass Strahlen oder Rand einzeln nachgezogen werden müssen.
class TagesSonne extends StatelessWidget {
  final double groesse;

  const TagesSonne({super.key, this.groesse = 15});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: groesse,
        height: groesse,
        child: const CustomPaint(painter: _SonnenMaler()),
      );
}

// ── Maße als Anteil der Kantenlänge ─────────────────────────────────────────

/// Radius der Scheibe.
const double _kScheibe = 0.24;

/// Strahlen: innerer und äußerer Abstand vom Mittelpunkt.
const double _kStrahlInnen = 0.34;
const double _kStrahlAussen = 0.46;

/// Strichstärke von Rand und Strahlen.
const double _kStrich = 0.085;

const int _kStrahlen = 8;

const Color _kGold = Color(0xFFF9A825);
const Color _kTinte = Color(0xFF1A1A1A);

class _SonnenMaler extends CustomPainter {
  const _SonnenMaler();

  @override
  void paint(Canvas canvas, Size size) {
    final mitte = size.center(Offset.zero);
    final k = size.shortestSide;
    final strich = Paint()
      ..color = _kTinte
      ..style = PaintingStyle.stroke
      ..strokeWidth = k * _kStrich
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < _kStrahlen; i++) {
      final richtung = Offset(cos(i * 2 * pi / _kStrahlen),
          sin(i * 2 * pi / _kStrahlen));
      canvas.drawLine(
        mitte + richtung * k * _kStrahlInnen,
        mitte + richtung * k * _kStrahlAussen,
        // Strahlen eine Spur kräftiger als der Rand — in 15 px gingen sie
        // sonst neben der Scheibe unter.
        strich..strokeWidth = k * _kStrich * 1.1,
      );
    }
    canvas.drawCircle(mitte, k * _kScheibe, Paint()..color = _kGold);
    canvas.drawCircle(mitte, k * _kScheibe, strich..strokeWidth = k * _kStrich);
  }

  @override
  bool shouldRepaint(_SonnenMaler alt) => false;
}
