import 'package:flutter/material.dart';

import '../l10n/uebersetzungen.dart';
import 'schaetz_balken.dart';

// ── Die Auflösung unter dem Schätz-Balken ────────────────────────────────────
//
// EIN Bauteil für Size It Up und das große Schätzen, damit beide Spiele nach
// dem Bestätigen gleich aussehen.
//
// Vorher hatte jedes Spiel seine eigene Fassung, und beide waren bunt: die
// Punktzahl wechselte je nach Ergebnis zwischen fünf Farben von Grün über
// Gelb und Orange bis Rot, der richtige Wert stand in Grün, beim Schätzen
// sprang die Zahl dazu elastisch auf.
//
// Jetzt in der Farbwelt des Balkens darüber:
//  - Die PUNKTE in Tinte, groß.
//  - Darunter EINE Zeile mit zwei gleich gebauten Angaben nebeneinander,
//    jede mit der Marke vom Balken davor — so ist ohne Legende klar, welche
//    Zahl zu welcher Marke gehört:
//      ● Deine Wahl: ×1,5     ▍ Richtig: ×3,3
//    ● der eigene Tipp (grüner Punkt mit Tintenrand, wie der Griff — und
//      bei Size It Up wie der grüne Umriss), ▍ die Wahrheit (Tintenstrich,
//      wie die Wahrheits-Marke auf dem Balken).
//
// Jede Zeile ist einzeilig und wird notfalls verkleinert statt umbrochen:
// Beide Spiele halten den Platz der Auflösung schon vor dem Bestätigen frei,
// und eine umbrechende Zeile würde den Knopf darunter verschieben.

/// Tinte und Grau der App.
const Color _kTinte = Color(0xFF1A1A1A);
const Color _kGrau = Color(0xFF888888);

/// Breite der Spalte, in der die Marken stehen.
const double _kMarkenSpalte = 12;

/// Durchmesser des grünen Punkts (Marke für den eigenen Tipp).
const double _kTippPunkt = 11;

/// Luft zwischen "Deine Wahl" und "Richtig", die nebeneinander stehen.
const double _kAbstandNebeneinander = 18;

class SchaetzErgebnis extends StatelessWidget {
  final int punkte;

  /// Der richtige Wert, fertig formatiert ("1,3 Mio.", "×3,3").
  final String richtig;

  /// Der eigene Tipp, in derselben Schreibweise wie [richtig].
  final String deinTipp;

  const SchaetzErgebnis({
    super.key,
    required this.punkte,
    required this.richtig,
    required this.deinTipp,
  });

  @override
  Widget build(BuildContext context) {
    Widget zeile(Widget kind) =>
        FittedBox(fit: BoxFit.scaleDown, child: kind);

    Widget wertZeile(Widget marke, String label, String wert) => zeile(Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: _kMarkenSpalte, child: Center(child: marke)),
            const SizedBox(width: 7),
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: label,
                  style: const TextStyle(
                      color: _kGrau, fontWeight: FontWeight.w600),
                ),
                const TextSpan(text: ' '),
                TextSpan(
                  text: wert,
                  style: const TextStyle(
                      color: _kTinte, fontWeight: FontWeight.w800),
                ),
              ]),
              maxLines: 1,
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
            ),
          ],
        ));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        zeile(Text(
          t('{p} Punkte', {'p': '$punkte'}),
          maxLines: 1,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _kTinte,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        )),
        const SizedBox(height: 2),
        // NEBENEINANDER in einer Zeile, der eigene Tipp zuerst: Erst liest
        // man, was man selbst gesagt hat, dann, was stimmt. Untereinander
        // kostete das eine ganze Textzeile Höhe — und die fehlt bei Size It
        // Up der Bühne. Notfalls wird die Zeile als Ganzes verkleinert, nie
        // umbrochen (siehe oben).
        zeile(Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            wertZeile(
              // Wie der Griff: Akzentgrün mit Tintenrand.
              Container(
                width: _kTippPunkt,
                height: _kTippPunkt,
                decoration: BoxDecoration(
                  color: kBalkenGewaehlt,
                  shape: BoxShape.circle,
                  border: Border.all(color: kBalkenRahmen, width: 1.5),
                ),
              ),
              t('Deine Wahl:'),
              deinTipp,
            ),
            const SizedBox(width: _kAbstandNebeneinander),
            wertZeile(
              // Dieselbe Form wie die Wahrheits-Marke auf dem Balken.
              Container(
                width: kWahrheitBreite * 0.7,
                height: kWahrheitHoehe * 0.5,
                decoration: BoxDecoration(
                  color: kBalkenEcht,
                  borderRadius: BorderRadius.circular(kWahrheitBreite),
                ),
              ),
              t('Richtig:'),
              richtig,
            ),
          ],
        )),
      ],
    );
  }
}
