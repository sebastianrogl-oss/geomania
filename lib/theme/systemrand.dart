/// Der Platz, den sich die System-Navigation am unteren Bildschirmrand nimmt
/// — und wie man ihn freihält.
///
/// ══ WARUM DAS NÖTIG IST ═══════════════════════════════════════════════════
///
/// Flutter zeichnet auf Android seit einiger Zeit randlos: die App liegt UNTER
/// der Navigationsleiste, nicht über ihr. Das sieht bei Hintergründen gut aus,
/// heißt aber, dass alles, was nicht ausdrücklich Abstand hält, teilweise unter
/// dem Gestenbalken bzw. der 3-Knopf-Leiste verschwindet. Betroffen war der
/// Weiter-Knopf im Lernpfad-Quiz: er saß mit festen 16 Pixeln am unteren Rand
/// der Spalte.
///
/// Die beiden Navigationsarten sind unterschiedlich hoch — der Gestenbalken
/// nimmt je nach Gerät rund 16 bis 24 Pixel, die 3-Knopf-Leiste rund 48 —, aber
/// sie kommen auf demselben Weg an: als `MediaQuery.padding.bottom`. Wer den
/// Wert mitnimmt, hat beide Fälle abgedeckt, ohne sie unterscheiden zu müssen.
/// Auf iOS ist es derselbe Wert für den Home-Indicator.
///
/// ══ WELCHES WERKZEUG WANN ═════════════════════════════════════════════════
///
/// FESTER KNOPF AM UNTEREN RAND → `SafeArea(top: false, …)` um den Bereich.
/// Der Knopf rutscht dann als Ganzes nach oben. Oben bleibt SafeArea bewusst
/// aus, weil die AppBar den oberen Rand schon selbst berücksichtigt und ein
/// zweiter Abstand eine Lücke unter der Kopfzeile ergäbe.
///
/// SCROLLBEREICH → [untererRand] auf das Padding der Liste. Hier wäre SafeArea
/// falsch: sie würde den Scrollbereich samt Hintergrund über der Leiste enden
/// lassen. Mit zusätzlichem Padding zeichnet der Hintergrund weiter bis zum
/// Bildschirmrand, und nur der INHALT lässt sich über die Leiste hinaus
/// scrollen — das ist das Verhalten, das man von Listen erwartet.
///
/// ══ TASTATUR ══════════════════════════════════════════════════════════════
///
/// Ist die Tastatur offen, geht `padding.bottom` von selbst auf 0 (der Platz
/// gehört dann zu `viewInsets`), und der Scaffold schiebt den Inhalt ohnehin
/// hoch. Deshalb steht hier `padding` und nicht `viewPadding`: mit letzterem
/// käme über der Tastatur ein Abstand dazu, den niemand braucht.
library;

import 'package:flutter/widgets.dart';

/// [eigenerAbstand] plus der Platz der System-Navigation unten.
///
/// Innerhalb einer SafeArea (oder eines MediaQuery.removePadding) ist der
/// Zuschlag 0 — der Abstand wird also nie doppelt gezählt.
double untererRand(BuildContext context, double eigenerAbstand) =>
    eigenerAbstand + MediaQuery.paddingOf(context).bottom;
