import 'package:flutter/material.dart';

/// Der 3D-Hauptknopf der App: Akzentgrün, Tintenrand, harter Schatten ohne
/// Weichzeichnung, Pillenform.
///
/// Herausgelöst aus [ChallengeFertigButton] (widgets/challenge_fertig_button
/// .dart), der ihn jetzt selbst benutzt. Vorher stand derselbe Container dort
/// und als Kopie in mehreren Screens — und im großen Schätzen gab es
/// stattdessen einen flachen Knopf mit kleinerem Radius ohne Rand. Mit einem
/// Bauteil kann der Stil nicht mehr auseinanderlaufen.
///
/// Reine Optik und Tipp: Klang und Haptik legt der Aufrufer fest, wie bisher.
class AppKnopf extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;

  const AppKnopf({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF4A9E4A),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 2.5),
          boxShadow: const [
            BoxShadow(
                color: Color(0xFF1A1A1A), offset: Offset(0, 4), blurRadius: 0),
          ],
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }
}
