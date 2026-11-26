/// Die Mechanik von "Size It Up": Verhältnis-Skala, Bewertung, Bühnenmaße.
///
/// Alles, was sich ohne Oberfläche entscheiden lässt, steht hier — die
/// Bühnenmaße eingeschlossen. Das ist keine Trennung um der Trennung willen:
/// Die Rechnung, die dafür sorgt, dass Land B bei keiner Reglerstellung aus
/// dem Bild läuft, ist die fehleranfälligste Stelle des ganzen Spiels und
/// lässt sich so gegen jedes Länderpaar des Datensatzes durchrechnen, statt
/// sie am Gerät zu erraten.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'locale_service.dart';
import 'skala_service.dart';

// ── Die Verhältnis-Skala ─────────────────────────────────────────────────────

/// Unteres und oberes Ende des Reglers: B ist ein Achtel von A bis achtmal A.
///
/// ══ WARUM LOGARITHMISCH ════════════════════════════════════════════════════
///
/// Weil die Frage multiplikativ ist. "Doppelt so groß" und "halb so groß" sind
/// gleich weit von "gleich groß" entfernt — auf einer linearen Achse von 0,125
/// bis 8 läge die 1 aber bei 11 % der Strecke, und die ganze untere Hälfte des
/// Spiels (alles, was kleiner als A ist) wäre auf ein Zehntel des Reglers
/// gequetscht, während "viermal" und "achtmal" die halbe Strecke bekämen.
///
/// Logarithmisch liegt die 1 genau in der Mitte, jede Verdopplung ist derselbe
/// Weg, und — das ist der eigentliche Gewinn — [SkalaErgebnis.abstand] misst
/// dann automatisch das VERHÄLTNIS statt der Differenz. Wer um den Faktor 2
/// daneben liegt, zahlt denselben Preis, egal ob bei ×0,25 oder bei ×4. Bei
/// einer linearen Achse wäre ein Fehler von 0,5 unten das Vierfache und oben
/// ein Nichts.
///
/// ══ ZWEI BEREICHE: MESSEN UND ZEIGEN ═══════════════════════════════════════
///
/// Der Regler MISST von 1/8 bis 8. Die Bühne ZEIGT bis ×4 (und ab ×1/4)
/// exakt; darüber hinaus wächst die Anzeige gedämpft weiter, bis zum
/// Anschlag — siehe [anzeigeVerhaeltnis]. Die Bewertung bekommt immer den
/// echten Reglerwert.
///
/// Getrennt, weil die beiden Grenzen verschiedene Fragen beantworten:
///
///  - DER MESS-BEREICH muss jede Antwort und jeden vernünftigen Tipp fassen,
///    mit Luft zum Anschlag. Die Paarauswahl (Phase 2) lässt Paare bis 3,5:1
///    zu; läge der Anschlag knapp darüber, verriete schon die Position ein
///    Extrem-Paar. Bei 8 bleibt nach beiden Seiten mehr als eine Verdopplung
///    Abstand.
///  - DIE ANZEIGE muss lesbar bleiben. Beide Länder teilen sich den Platz
///    (siehe [buehneMasse]); je extremer das Verhältnis, desto kleiner wird
///    das kleinere. Exakt bis ×8 hieße eine Kante von 35 % der größeren —
///    bei ungünstigen Formen auf 320 Pixeln ein Fleck.
const double kVerhaeltnisMin = 1 / 8;
const double kVerhaeltnisMax = 8;

/// Bis hierher (und ab dem Kehrwert) zeichnet die Bühne das Verhältnis
/// EXAKT.
///
/// ×4 und nicht ×3: Zwei Übungspaare liegen knapp jenseits von 3:1
/// (Italien/Österreich ×0,28, Island/Finnland ×3,29), und die Paarauswahl
/// lässt bis 3,5:1 zu. Bei einer Schwelle von 3 führe die Auflösung bei
/// solchen Paaren eine gedämpfte Größe an — das Bild zeigte nicht das
/// Verhältnis, nach dem die Punkte vergeben werden. Mit 4 liegt jede
/// mögliche Wahrheit im exakten Bereich; gedämpft wird nur, was ein Spieler
/// über die Wahrheit hinaus zieht.
const double kAnzeigeExaktBis = 4;

/// Was die Bühne am Anschlag (×8 bzw. ×1/8) zeichnet.
///
/// Gewählt so, dass ×8 sichtbar größer ist als ×5 (gut ein Drittel mehr Fläche),
/// das kleinere Land aber auf 320 Pixeln nicht unter [kMindestKante] fällt.
const double kAnzeigeAmAnschlag = 6.5;

/// Das Verhältnis, das die Bühne zeichnet.
///
/// ══ DIE KURVE ══════════════════════════════════════════════════════════════
///
/// Gerechnet auf der logarithmischen Achse, x = ln(Verhältnis), s = ln 4:
///
///     |x| ≤ s:   y = x                              (exakt)
///     |x| > s:   y = s + ln(1 + k·(|x| − s)) / k    (gedämpft)
///
/// Die gedämpfte Hälfte beginnt mit Steigung 1 — es gibt keinen Knick an
/// der Schwelle, das Bild wird nicht plötzlich träge — und flacht danach
/// immer weiter ab, ohne je null zu werden: Jede Reglerbewegung bis zum
/// Anschlag verändert das Bild. Ein harter Deckel ließ hier zuvor alles
/// einfrieren, und ein Regler, der nichts bewirkt, fühlt sich defekt an.
///
/// k wird nicht von Hand gesetzt, sondern so bestimmt, dass der Anschlag
/// genau [kAnzeigeAmAnschlag] zeigt ([_daempfung]). Gespiegelt am unteren
/// Ende: ×1/8 zeigt 1/6,5.
///
///     Regler   ×1   ×3   ×4    ×5    ×6    ×7    ×8
///     Bühne    ×1   ×3   ×4   ×4,9  ×5,5  ×6,1  ×6,5
///
/// (Die Zahlen prüft ein Test gegen die Kurve.)
double anzeigeVerhaeltnis(double v) {
  if (v <= 0) return v;
  final x = log(v);
  final s = log(kAnzeigeExaktBis);
  if (x.abs() <= s) return v;
  final y = s + _daempfe(x.abs() - s, _daempfung);
  return exp(x.isNegative ? -y : y);
}

double _daempfe(double u, double k) => log(1 + k * u) / k;

/// Die Dämpfung k, bei der der Anschlag genau [kAnzeigeAmAnschlag] zeigt.
/// Per Bisektion: [_daempfe] fällt in k streng monoton.
final double _daempfung = () {
  final u = log(kVerhaeltnisMax / kAnzeigeExaktBis);
  final ziel = log(kAnzeigeAmAnschlag / kAnzeigeExaktBis);
  var lo = 1e-6, hi = 100.0;
  for (var i = 0; i < 80; i++) {
    final mitte = (lo + hi) / 2;
    if (_daempfe(u, mitte) > ziel) {
      lo = mitte;
    } else {
      hi = mitte;
    }
  }
  return (lo + hi) / 2;
}();

/// Reglerstufen. 500 wie bei den logarithmischen Kategorien des großen
/// Schätzens ([SkalaService] kennt dieselbe Zahl) — das sind 0,55 % Unterschied
/// je Stufe, feiner als jeder Finger trifft.
const int kReglerStufen = 500;

/// Die Skala hinter dem Regler. Rechnet zwischen Verhältnis und Reglerposition
/// um und misst den Abstand für die Bewertung.
SkalaErgebnis verhaeltnisSkala() => SkalaErgebnis(
      min: kVerhaeltnisMin,
      max: kVerhaeltnisMax,
      // Auf einer Log-Achse sitzen die Stufen auf der Position, nicht auf dem
      // Wert — schritt ist hier nur ein Notwert für Aufrufer, die ihn blind
      // auslesen (siehe SkalaErgebnis).
      schritt: (kVerhaeltnisMax - kVerhaeltnisMin) / kReglerStufen,
      format: formatiereVerhaeltnis,
      logarithmisch: true,
    );

/// "×0,5", "×1", "×2,5" — die Zahl, die der Regler anzeigt.
///
/// ══ WARUM SIE ÜBERHAUPT ANGEZEIGT WIRD ═════════════════════════════════════
///
/// Erwogen war auch, sie wegzulassen, damit der Spieler nur die Formen
/// vergleicht. Dagegen spricht dreierlei: Sie verrät nichts — sie benennt
/// nur, was der Spieler selbst eingestellt hat, und die Information steht ihm
/// als Bild ohnehin vor Augen. Sie gibt ihm die Sprache für das, was er
/// schätzt ("etwa doppelt so groß"), und genau die soll das Spiel beibringen.
/// Und das große Schätzen zeigt seinen Wert ebenfalls auf dem Regler — ein
/// Regler ohne Zahl wäre in dieser App der Sonderfall.
///
/// Zwei Nachkommastellen unter ×1, eine darüber: Der Unterschied zwischen
/// ×0,12 und ×0,13 ist derselbe Faktor wie zwischen ×7,5 und ×8,1, und die
/// Anzeige soll unten nicht gröber werden als der Regler.
String formatiereVerhaeltnis(double v) {
  final stellen = v < 1 ? 2 : (v < 10 ? 1 : 0);
  final s = v.toStringAsFixed(stellen);
  // Nachkommanullen weg: "×2,0" liest sich falsch genau.
  final geputzt = s.contains('.')
      ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : s;
  // Komma im Deutschen, Punkt im Englischen — wie überall sonst in der App.
  return '×${LocaleService.istEnglisch ? geputzt : geputzt.replaceAll('.', ',')}';
}

/// Die Striche unter dem Regler: die Zweierpotenzen lang, die Zwischenwerte
/// kurz.
///
/// Zweierpotenzen, weil das die Sprache dieses Spiels ist — halb, gleich,
/// doppelt. Auf der Log-Achse sitzen sie zudem in gleichmäßigen Abständen,
/// die Skala wirkt dadurch wie ein Lineal und nicht wie ein Zufallsmuster.
List<double> reglerMarkenLang() => const [1 / 8, 1 / 4, 1 / 2, 1, 2, 4, 8];
List<double> reglerMarkenKurz() => const [
      1 / 6, 1 / 3, 2 / 3, 1.5, 3, 6,
    ];

// ── Übungspaare ──────────────────────────────────────────────────────────────

/// Ein Länderpaar: A ist der Bezug, B wird geschätzt.
typedef LaenderPaar = (String a, String b);

/// Die Paare des Übungsmodus (Phase 1, erreichbar über den Debug-Bereich).
///
/// AUSGESUCHT, NICHT GEWÜRFELT — der Übungsmodus soll das ganze Spiel zeigen,
/// nicht eine zufällige Ecke davon. Drei Kriterien:
///
///  1. ÜBER DAS GANZE SPEKTRUM. Die Verhältnisse liegen von ×0,28 bis ×3,3
///     gleichmäßig auf der logarithmischen Achse — jede Stelle des Reglers
///     kommt einmal vor. Mit lauter Paaren nahe ×1 (und davon gibt es unter
///     bekannten Ländern die meisten) ließe sich weder der Regler noch die
///     Bühne beurteilen.
///  2. VERSCHIEDENE FORMEN. Kompakte Klötze (Deutschland, Ägypten), lange
///     dünne Länder (Chile, Norwegen, Schweden), Inseln und Inselketten
///     (Japan, Großbritannien, Kuba, Island, Neuseeland) und ein flacher
///     Streifen (Nepal). Genau hier zeigt sich, ob die Normierung über die
///     FLÄCHE statt über die Bounding-Box trägt.
///  3. BEKANNTE LÄNDER. Ein Umriss, den man nicht erkennt, macht aus der
///     Schätzung ein Ratespiel.
///
/// Kein Land kommt öfter als zweimal vor. Die Reihenfolge ist fest und wird
/// nicht gemischt: Beim Ausprobieren soll sich "Paar 7" auf dasselbe Paar
/// beziehen wie beim letzten Durchgang.
///
/// Die Tages-Challenge (Phase 2) zieht ihre Paare später selbst aus dem
/// Datensatz; diese Liste bleibt dem Übungsmodus.
const List<LaenderPaar> kUebungsPaare = [
  ('DE', 'FR'), // ×1,54 — der Einstieg: zwei Nachbarn, leicht verschieden
  ('IT', 'AT'), // ×0,28 — deutlich kleiner
  ('JP', 'GR'), // ×0,35 — Inselkette gegen Halbinsel
  ('GB', 'CU'), // ×0,45 — zwei Inseln
  ('EG', 'FR'), // ×0,55
  ('MA', 'PL'), // ×0,70
  ('SE', 'ES'), // ×1,12 — lang und dünn gegen kompakt, fast gleich groß
  ('KE', 'TR'), // ×1,35
  ('CL', 'PE'), // ×1,70 — der Formtest schlechthin
  ('NP', 'NO'), // ×2,20 — flacher Streifen gegen Fjordküste
  ('NZ', 'CL'), // ×2,80
  ('IS', 'FI'), // ×3,29 — Insel gegen Festland, am oberen Ende
];

// ── Bewertung ────────────────────────────────────────────────────────────────

/// Höchstpunktzahl je Runde — dieselbe wie beim großen Schätzen, damit sich
/// die beiden Tages-Challenges vergleichen lassen.
const int kMaxPunkteProRunde = 100;

/// Bezugsspanne der Bewertung als Faktor von unten nach oben: 25, also die
/// frühere Reglerspanne 1/5 bis 5. Daran ist die Kurve kalibriert — siehe
/// [punkteFuer]. Wer sie ändert, ändert die Strenge.
const double kBewertungsSpanne = 25;

/// Punkte für einen Tipp.
///
/// Dieselbe Kurve wie beim großen Schätzen (100·e^(−dev/17), dort gegen die
/// frühere Stufenfunktion kalibriert), und derselbe Abstandsbegriff: [dev] ist
/// der Anteil an der Reglerlänge in Prozent. Auf der logarithmischen Achse ist
/// das automatisch ein Verhältnis-Fehler.
///
/// Was dabei herauskommt, in Faktoren gedacht:
///
///   daneben um   ×1,05   ×1,1   ×1,25   ×1,5   ×2   ×2,5   ×3   ×4   ×5
///   Punkte          91      84      67     48   28     19   13    8    5
///
/// Diese Zahlen sind gerechnet, nicht geschätzt — ein Test prüft sie gegen
/// die Kurve. Eine von Hand aufgeschriebene Tabelle stand hier zweimal
/// falsch da (beim ersten Mal an vier von sieben Stellen, beim zweiten Mal
/// durchgehend, weil die Reglerspanne sich geändert hatte). Eine falsche
/// Tabelle im Kommentar ist schlimmer als gar keine: Danach justiert jemand
/// die Kurve.
///
/// ══ DIE STRENGE HÄNGT NICHT AM REGLER ══════════════════════════════════════
///
/// [dev] wird gegen eine FESTE Bezugsspanne gerechnet ([kBewertungsSpanne]),
/// nicht gegen die Reglerlänge. Früher war es die Reglerlänge, und jede
/// Änderung am Anschlag verschob still die Punkte: Mit einem Anschlag von 8
/// gab ein Faktor-2-Fehler 38 Punkte, mit 5 nur 28. Jetzt lässt sich der
/// Mess-Bereich weiten, ohne dass ein Tipp anders bewertet wird.
///
/// 28 Punkte für "doppelt so groß geschätzt" ist streng, aber angemessen:
/// Bei Paaren bis 3,5:1 ist der Unterschied zwischen ×1,5 und ×3 auf dem
/// Schirm unübersehbar. Wer ihn verfehlt, hat nicht knapp daneben gelegen.
///
/// Gerechnet wird mit dem ECHTEN Reglerwert, nie mit dem, was die Bühne nach
/// [anzeigeVerhaeltnis] zeichnet: Ein Tipp von ×7 bei einer Wahrheit von ×3
/// ist schlechter als einer von ×5, auch wenn beide gleich aussehen.
int punkteFuer(double tipp, double echt) {
  if (tipp <= 0 || echt <= 0) return 0;
  final dev = ((log(tipp) - log(echt)).abs() / log(kBewertungsSpanne) * 100)
      .clamp(0.0, 100.0);
  return (kMaxPunkteProRunde * exp(-dev / 17))
      .round()
      .clamp(0, kMaxPunkteProRunde);
}

// ── Bühnenmaße ───────────────────────────────────────────────────────────────

/// Waagerechter Abstand zwischen den beiden Umrissen, als Anteil der Breite.
///
/// Enger als früher (0,10): Die beiden stehen dichter beieinander, und der
/// gewonnene Platz geht an die Umrisse. Die Ländernamen darunter weichen
/// einander inzwischen selbst aus (SizeItUpMaler._namen), der Abstand muss
/// sie nicht mehr trennen. Bei 0,06 bleibt auf 320 Pixeln ein klarer Spalt
/// von rund 18 Pixeln.
const double kBuehneLuecke = 0.06;

/// Kleinste Kante, die das kleinere Land am Anschlag behalten muss.
///
/// EIN PRÜFWERT, KEIN EINGRIFF. Früher wurde ein winziges B auf diese Größe
/// angehoben — das verfälschte das Verhältnis, und genau das darf die Bühne
/// nicht mehr. Stattdessen sorgt die gedämpfte Anzeige dafür, dass es gar nicht
/// so weit kommt, und ein Test rechnet jedes Paar auf 320 Pixeln dagegen.
const double kMindestKante = 12.0;

/// Fläche eines projizierten Rings nach der Trapezformel.
///
/// Auf der flächentreuen Projektion ist diese Zahl proportional zur echten
/// Fläche — genau das macht sie brauchbar, um einen Umriss auf eine
/// VORGEGEBENE Fläche zu skalieren.
double ringFlaeche(List<Offset> ring) {
  if (ring.length < 3) return 0;
  var s = 0.0;
  for (var i = 0; i < ring.length; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % ring.length];
    s += a.dx * b.dy - b.dx * a.dy;
  }
  return s.abs() / 2;
}

/// Fläche aller Ringe zusammen.
///
/// Löcher gibt es hier nicht: Beim Laden wird je Polygon nur der äußere Ring
/// übernommen (siehe geo_umrisse.dart), Inseln sind eigene Ringe und zählen
/// zu Recht dazu.
double ringeFlaeche(List<List<Offset>> ringe) =>
    ringe.fold(0.0, (s, r) => s + ringFlaeche(r));

/// Die fertig gerechnete Bühne für EINE Reglerstellung.
class SizeItUpMasse {
  /// Linearer Faktor für die Ringe von A.
  final double skalaA;

  /// Linearer Faktor für die Ringe von B.
  final double skalaB;

  /// Linearer Faktor für den stehengebliebenen Tipp — null vor dem Bestätigen.
  final double? skalaTipp;

  /// Das Verhältnis, das tatsächlich gezeichnet wird (nach der Dämpfung).
  final double gezeigt;

  /// Wird gerade gedämpft gezeichnet (jenseits von [kAnzeigeExaktBis])?
  final bool gedaempft;

  const SizeItUpMasse({
    required this.skalaA,
    required this.skalaB,
    this.skalaTipp,
    required this.gezeigt,
    required this.gedaempft,
  });

  static const leer = SizeItUpMasse(
      skalaA: 0, skalaB: 0, gezeigt: 1, gedaempft: false);
}

/// Rechnet die Bühne aus — JE REGLERSTELLUNG.
///
/// ══ GEMEINSAM EINGEPASST ═══════════════════════════════════════════════════
///
/// Beide Länder teilen sich den Platz. Das Paar wird als Ganzes so groß
/// gezeichnet, wie die Bühne es zulässt: Wird B größer, rückt A optisch
/// etwas zurück, wird B kleiner, wächst A nach. Das Verhältnis der beiden
/// GEZEICHNETEN Flächen ist dabei immer exakt [verhaeltnis] (bis [kAnzeigeExaktBis]).
///
/// Vorher stand A fest, und der Platz wurde für den schlimmsten Fall
/// reserviert — B am Anschlag. Das hielt B zwar im Bild, ließ aber bei jeder
/// normalen Runde den größten Teil der Bühne leer und machte beide Länder
/// klein. Jetzt füllt jede Stellung die Bühne.
///
/// Weil der Faktor eine stetige Funktion des Reglers ist (ein Minimum aus
/// Quotienten, die alle stetig in der Wurzel des Verhältnisses sind), atmet
/// das Bild beim Ziehen gleichmäßig — es springt nicht.
///
/// ══ DER TIPP ZÄHLT MIT ═════════════════════════════════════════════════════
///
/// Nach dem Bestätigen steht der Tipp als Umriss neben der fahrenden
/// Wahrheit. Eingepasst wird auf das GRÖSSERE der beiden B — sonst liefe ein
/// zu groß geschätzter Tipp aus dem Bild, sobald die Wahrheit kleiner fährt.
///
/// ══ WARUM ÜBER DIE FLÄCHE UND NICHT ÜBER DIE BOUNDING-BOX ══════════════════
///
/// Weil das Spiel von Flächen handelt. Zwei Länder auf dieselbe Bounding-Box
/// zu skalieren heißt, Chile und Nepal gleich groß zu zeichnen — der ganze
/// Vergleich wäre eine Lüge. Jeder Umriss wird deshalb über seine eigene
/// projizierte Fläche normiert: `1/sqrt(Fläche)` bringt ihn auf die Fläche 1,
/// danach bestimmt allein der gewünschte Flächenanteil die Größe.
///
/// Das wahre Verhältnis stammt aus den Flächenangaben des Datensatzes, nicht
/// aus der Geometrie — und das ist Absicht. Die gezeichneten Umrisse sind
/// vereinfacht und um Exklaven und Kleinstinseln bereinigt; ihre Polygonfläche
/// weicht dadurch um einige Prozent von der amtlichen Zahl ab. Weil beide
/// Umrisse über ihre EIGENE Polygonfläche normiert werden und erst danach das
/// Verhältnis angelegt wird, zeigt das Bild exakt das Verhältnis, das auch
/// bewertet wird.
SizeItUpMasse buehneMasse({
  required Size flaeche,
  required Rect bboxA,
  required Rect bboxB,
  required double flaecheProjA,
  required double flaecheProjB,
  required double verhaeltnis,
  double? tipp,
}) {
  if (flaeche.width <= 0 || flaeche.height <= 0) return SizeItUpMasse.leer;
  if (flaecheProjA <= 0 || flaecheProjB <= 0) return SizeItUpMasse.leer;
  if (bboxA.width <= 0 || bboxA.height <= 0) return SizeItUpMasse.leer;
  if (bboxB.width <= 0 || bboxB.height <= 0) return SizeItUpMasse.leer;

  // Schritt 1: Beide Umrisse auf die Fläche 1 bringen.
  final einheitA = 1 / sqrt(flaecheProjA);
  final einheitB = 1 / sqrt(flaecheProjB);

  // Schritt 2: Die Dämpfung — nur fürs Bild, gemessen wird ungedämpft.
  final gezeigt = anzeigeVerhaeltnis(verhaeltnis);
  final tippGezeigt = tipp == null ? null : anzeigeVerhaeltnis(tipp);

  // Schritt 3: Der gemeinsame Hebel t. A bekommt die Fläche t², B die Fläche
  // gezeigt·t²; die Kanten wachsen mit der Wurzel. Platz braucht das größere
  // der beiden B (Wahrheit oder Tipp).
  final bWurzel = sqrt(max(gezeigt, tippGezeigt ?? 0));
  final luecke = flaeche.width * kBuehneLuecke;
  final breitePro = bboxA.width * einheitA + bboxB.width * einheitB * bWurzel;
  final hoehePro =
      max(bboxA.height * einheitA, bboxB.height * einheitB * bWurzel);
  if (breitePro <= 0 || hoehePro <= 0) return SizeItUpMasse.leer;

  final t = min((flaeche.width - luecke) / breitePro, flaeche.height / hoehePro);
  if (t <= 0) return SizeItUpMasse.leer;

  return SizeItUpMasse(
    skalaA: einheitA * t,
    skalaB: einheitB * t * sqrt(gezeigt),
    skalaTipp: tippGezeigt == null ? null : einheitB * t * sqrt(tippGezeigt),
    gezeigt: gezeigt,
    gedaempft: gezeigt != verhaeltnis,
  );
}
