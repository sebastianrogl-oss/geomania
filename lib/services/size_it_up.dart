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
/// ══ WARUM GENAU 1/5 BIS 5 ══════════════════════════════════════════════════
///
/// Zwei Gründe, und der zweite ist nachgemessen.
///
/// ERSTENS: Die Paarauswahl (Phase 2) lässt nur Paare bis zu einem Verhältnis
/// von 3,5:1 zu. Der Regler reicht bewusst weiter — läge seine Spanne genau
/// auf der Spanne der möglichen Antworten, wäre jedes Extrem-Paar schon
/// dadurch verraten, dass die Wahrheit am Anschlag liegt.
///
/// ZWEITENS, UND DAS GAB DEN AUSSCHLAG: Die Reglerspanne bestimmt, wie groß
/// die Länder auf dem Schirm sein dürfen. B muss am oberen Anschlag neben A
/// passen, und seine KANTE wächst mit der Wurzel des Verhältnisses. Bei einem
/// Anschlag von 8 ist B dort 2,83-mal so breit wie A — A darf dann höchstens
/// ein Viertel der Breite belegen und ist auf einem 412er-Schirm rund 70
/// Pixel groß. Gerendert sah das aus wie zwei Briefmarken in einer leeren
/// Fläche: Bei einem normalen Verhältnis blieben zwei Drittel der Bühne leer.
///
/// Bei einem Anschlag von 5 ist B dort nur noch 2,24-mal so breit, A bekommt
/// rund 100 Pixel, und eine typische Runde füllt die Bühne.
///
/// Der Preis ist ehrlich zu benennen: Paare jenseits von 3,5:1 fallen aus dem
/// Spiel. Das sind genau die, bei denen ein Mensch ohnehin nur noch "viel
/// größer" sagen kann — der Spielwert liegt im Bereich, in dem man sich
/// wirklich entscheiden muss.
const double kVerhaeltnisMin = 1 / 5;
const double kVerhaeltnisMax = 5;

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
  return '×${geputzt.replaceAll('.', ',')}';
}

/// Die Striche unter dem Regler: die Zweierpotenzen lang, die Zwischenwerte
/// kurz.
///
/// Zweierpotenzen, weil das die Sprache dieses Spiels ist — halb, gleich,
/// doppelt. Auf der Log-Achse sitzen sie zudem in gleichmäßigen Abständen,
/// die Skala wirkt dadurch wie ein Lineal und nicht wie ein Zufallsmuster.
List<double> reglerMarkenLang() => const [1 / 4, 1 / 2, 1, 2, 4];
List<double> reglerMarkenKurz() => const [
      1 / 5, 1 / 3, 2 / 3, 1.5, 3, 5,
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
/// ══ DIE SPANNE BESTIMMT DIE STRENGE ════════════════════════════════════════
///
/// [dev] ist ein ANTEIL AN DER REGLERLÄNGE, also hängt die Strenge direkt an
/// [kVerhaeltnisMin]/[kVerhaeltnisMax]: Mit dem früheren Anschlag von 8 gab
/// ein Faktor-2-Fehler noch 38 Punkte, mit 5 sind es 28. Wer die Spanne
/// anfasst, verschiebt die Bewertung mit — der Test oben sagt es ihm.
///
/// 28 Punkte für "doppelt so groß geschätzt" ist streng, aber angemessen:
/// Bei Paaren bis 3,5:1 ist der Unterschied zwischen ×1,5 und ×3 auf dem
/// Schirm unübersehbar. Wer ihn verfehlt, hat nicht knapp daneben gelegen.
int punkteFuer(double tipp, double echt) {
  final sk = verhaeltnisSkala();
  final dev = sk.abstand(tipp, echt).clamp(0.0, 100.0);
  return (kMaxPunkteProRunde * exp(-dev / 17))
      .round()
      .clamp(0, kMaxPunkteProRunde);
}

/// Der Abstand zwischen Tipp und Wahrheit als Faktor — immer ≥ 1.
///
/// Für die Ergebnis-Anzeige: "um das 1,8-fache daneben" sagt einem Spieler
/// mehr als "17 % der Reglerlänge".
double fehlerFaktor(double tipp, double echt) {
  if (tipp <= 0 || echt <= 0) return 1;
  final f = tipp / echt;
  return f >= 1 ? f : 1 / f;
}

// ── Bühnenmaße ───────────────────────────────────────────────────────────────

/// Waagerechter Abstand zwischen den beiden Umrissen, als Anteil der Breite.
///
/// Großzügiger als nötig aussieht: Unter den Umrissen stehen die Ländernamen,
/// und bei 0,06 liefen "Deutschland" und "Frankreich" ineinander, sobald B
/// klein war. Der Abstand trennt nicht die Formen, sondern die Beschriftung.
const double kBuehneLuecke = 0.10;

/// Kleinste sichtbare Kantenlänge von Land B.
///
/// NUR ANZEIGE. Fällt B unter diesen Wert, wird es auf ihn angehoben, damit
/// nicht ein unsichtbarer Punkt dasteht. Die Bewertung rechnet immer mit dem
/// echten Reglerwert — siehe [SizeItUpMasse.bGedeckelt].
const double kBMindestKante = 12.0;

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

/// Die fertig gerechnete Bühne: wie groß A gezeichnet wird und wie groß B bei
/// einem gegebenen Verhältnis.
class SizeItUpMasse {
  /// Linearer Faktor für die Ringe von A.
  final double skalaA;

  /// Linearer Faktor für die Ringe von B bei Verhältnis 1. Bei Verhältnis r
  /// ist es `skalaB1 * sqrt(r)` — die FLÄCHE wächst mit r, die Kante mit
  /// deren Wurzel.
  final double skalaB1;

  /// Wurde [skalaB1] angehoben, damit ein winziges B sichtbar bleibt?
  final bool bGedeckelt;

  const SizeItUpMasse({
    required this.skalaA,
    required this.skalaB1,
    required this.bGedeckelt,
  });

  /// Linearer Faktor für B beim Verhältnis [verhaeltnis].
  double skalaBFuer(double verhaeltnis) => skalaB1 * sqrt(max(verhaeltnis, 0));
}

/// Rechnet die Bühne aus — EINMAL JE RUNDE, nicht je Reglerstellung.
///
/// ══ WARUM DAS DER KERN IST ═════════════════════════════════════════════════
///
/// Land A muss fest stehen, während B wächst und schrumpft; das ist die ganze
/// Mechanik. Würde die Bühne auf die AKTUELLE Größe von B passen, änderte sich
/// A bei jeder Fingerbewegung mit, und der Vergleich wäre wertlos.
///
/// Also wird der Platz für den SCHLIMMSTEN FALL gerechnet — B am oberen
/// Anschlag des Reglers. Danach steht A fest, und B läuft bei keiner
/// Reglerstellung über den Rand. Ein Deckel in der Anzeige wird dadurch zur
/// reinen Absicherung statt zur Regel.
///
/// ══ WARUM ÜBER DIE FLÄCHE UND NICHT ÜBER DIE BOUNDING-BOX ══════════════════
///
/// Weil das Spiel von Flächen handelt. Zwei Länder auf dieselbe Bounding-Box
/// zu skalieren heißt, Chile und Nepal gleich groß zu zeichnen — der ganze
/// Vergleich wäre eine Lüge. Jeder Umriss wird deshalb über seine eigene
/// projizierte Fläche normiert: `1/sqrt(Fläche)` bringt ihn auf die Fläche 1,
/// danach bestimmt allein der gewünschte Flächenanteil die Größe.
///
/// [echtesVerhaeltnis] stammt aus den Flächenangaben des Datensatzes, nicht
/// aus der Geometrie — und das ist Absicht. Die gezeichneten Umrisse sind
/// vereinfacht und um Exklaven und Kleinstinseln bereinigt; ihre Polygonfläche
/// weicht dadurch um einige Prozent von der amtlichen Zahl ab. Weil beide
/// Umrisse über ihre EIGENE Polygonfläche normiert werden und erst danach das
/// Verhältnis aus dem Datensatz angelegt wird, zeigt das Bild exakt das
/// Verhältnis, das auch bewertet wird. Andernfalls würde die Auflösung eine
/// Größe anfahren, die nicht zur Punktzahl passt.
SizeItUpMasse buehneMasse({
  required Size flaeche,
  required Rect bboxA,
  required Rect bboxB,
  required double flaecheProjA,
  required double flaecheProjB,
  double maxVerhaeltnis = kVerhaeltnisMax,
}) {
  const leer = SizeItUpMasse(skalaA: 0, skalaB1: 0, bGedeckelt: false);
  if (flaeche.width <= 0 || flaeche.height <= 0) return leer;
  if (flaecheProjA <= 0 || flaecheProjB <= 0) return leer;
  if (bboxA.width <= 0 || bboxA.height <= 0) return leer;
  if (bboxB.width <= 0 || bboxB.height <= 0) return leer;

  // Schritt 1: Beide Umrisse auf die Fläche 1 bringen.
  final einheitA = 1 / sqrt(flaecheProjA);
  final einheitB = 1 / sqrt(flaecheProjB);

  // Schritt 2: Der gemeinsame Hebel t. A bekommt die Fläche t², B am oberen
  // Anschlag die Fläche maxVerhaeltnis·t²; die Kanten wachsen mit der Wurzel.
  final bMax = sqrt(maxVerhaeltnis);
  final luecke = flaeche.width * kBuehneLuecke;
  final breitePro = bboxA.width * einheitA + bboxB.width * einheitB * bMax;
  final hoeheProA = bboxA.height * einheitA;
  final hoeheProB = bboxB.height * einheitB * bMax;
  if (breitePro <= 0) return leer;

  final tBreite = (flaeche.width - luecke) / breitePro;
  final tHoehe = min(flaeche.height / hoeheProA, flaeche.height / hoeheProB);
  final t = min(tBreite, tHoehe);
  if (t <= 0) return leer;

  // Schritt 3: Der Sichtbarkeits-Boden für ein winziges B. Gemessen am
  // unteren Anschlag — nur wenn B selbst dort noch unsichtbar wäre, wird
  // angehoben.
  var skalaB1 = einheitB * t;
  final kanteBKlein =
      max(bboxB.width, bboxB.height) * skalaB1 * sqrt(kVerhaeltnisMin);
  var gedeckelt = false;
  if (kanteBKlein < kBMindestKante && kanteBKlein > 0) {
    skalaB1 *= kBMindestKante / kanteBKlein;
    gedeckelt = true;
  }

  return SizeItUpMasse(
    skalaA: einheitA * t,
    skalaB1: skalaB1,
    bGedeckelt: gedeckelt,
  );
}
