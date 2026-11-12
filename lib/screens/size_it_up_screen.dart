
import 'package:flutter/material.dart';

import '../data/country_rankings.dart';
import '../l10n/uebersetzungen.dart';
import '../services/geo_umrisse.dart';
import '../services/knopf_rueckmeldung.dart';
import '../services/regler_rastung.dart';
import '../services/size_it_up.dart';
import '../theme/app_theme.dart';
import '../theme/systemrand.dart';
import '../widgets/schaetz_balken.dart';
import '../widgets/size_it_up_buehne.dart';

// ── Maße ─────────────────────────────────────────────────────────────────────
//
// Leitgröße ist die Höhe der Bühne; der Rest der Spalte hängt an ihr. Die
// Seitenränder bleiben absolut — die gehören zum Bildschirm, nicht zur Figur.

const double _kSeitenrand = 16;

/// Die Bühne bekommt, was übrig bleibt — über [Expanded], nicht über einen
/// Anteil der Bildschirmhöhe.
///
/// Ein fester Anteil (0,40) stand hier zuerst und lief auf einem 320×568-Gerät
/// um 52 Pixel über: Frage, Faktor-Pille, Regler, Auflösung und Knopf brauchen
/// zusammen mehr, als ein Sechstel-Rest hergibt, und bei großer Schriftskala
/// erst recht. Mit [Expanded] passt die Spalte immer, und die Bühne nimmt
/// genau den Platz, der nicht gebraucht wird.
const double _kAbstandBuehneRegler = 16;
const double _kAbstandReglerKnopf = 14;

/// Seitenverhältnis der Bühne (Breite zu Höhe).
///
/// NICHT frei gewählt, sondern an gerenderten Bildern abgelesen.
///
/// Die Bühne muss Platz für B am oberen Anschlag reservieren — dort ist B das
/// 2,24-fache von A's Kantenlänge (Wurzel aus 5). Bei einer typischen Runde
/// (Verhältnis nahe 1) bleibt dieser Platz leer, und je höher die Bühne ist,
/// desto mehr davon ist tote Fläche ÜBER den beiden Ländern: Der erste
/// Entwurf mit 1,18 zeigte zwei Umrisse, die unten in einer großen leeren
/// Fläche klebten.
///
/// Flacher gewählt verschiebt sich die Reserve nach rechts statt nach oben,
/// und die Spalte bekommt den Rest. Die Umrisse werden dadurch etwas kleiner
/// (die Höhe begrenzt jetzt statt der Breite), stehen aber in einer Fläche,
/// die sie auch füllen.
const double _kBuehneSeitenverhaeltnis = 1.45;

/// Kleinste Höhe, bei der die Bühne noch spielbar ist.
///
/// Darunter sind die Umrisse zu klein, um Flächen zu vergleichen — und genau
/// das ist das Spiel. Gerendert bei 320×568 und Schriftskala 1,5 schrumpfte
/// die Bühne auf einen 40 Pixel hohen Streifen zusammen, auf dem die beiden
/// Länder nur noch grüne Flecken waren: Die Spalte verteilte ihren Platz, und
/// die Bühne war das einzige Kind, das nachgeben konnte.
///
/// Jetzt gibt sie nicht mehr nach. Passt die Spalte dadurch nicht mehr auf
/// den Schirm, scrollt sie — lieber scrollen als ein unspielbares Bild.
const double _kBuehneMindestHoehe = 190;

/// Höhe des Auflösungs-Bereichs — RESERVIERT, auch bevor es etwas aufzulösen
/// gibt.
///
/// Erschiene die Auflösung erst beim Bestätigen, schrumpfte die Bühne in
/// demselben Moment um ihre Höhe — und mit ihr Land A. Genau das darf nicht
/// passieren: A steht fest, das ist die Mechanik. Der Platz ist deshalb von
/// Anfang an da und bleibt leer.
///
/// Wächst mit der Schriftskala mit, weil der Inhalt zwei Textzeilen und eine
/// große Zahl ist. 66 reichten dafür nicht ganz (13 Pixel Überlauf,
/// nachgemessen) — und weil die genaue Zeilenhöhe von der Schrift abhängt,
/// steht in dem Kasten zusätzlich ein FittedBox: Was trotzdem nicht passt,
/// wird kleiner gezeichnet statt überzulaufen.
double _aufloesungsHoehe(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(78);

/// Size It Up — Phase 1: eine einzelne, spielbare Runde.
///
/// ══ DAS SPIEL ══════════════════════════════════════════════════════════════
///
/// Links steht Land A in fester Größe, rechts Land B. Der Regler bestimmt, wie
/// groß B im Vergleich zu A gezeichnet wird; der Spieler stellt ein, wie groß
/// er B für WIRKLICH hält. Nach dem Bestätigen fährt B auf seine wahre Größe,
/// und der Tipp bleibt als gedämpfter Umriss stehen.
///
/// ══ WAS HIER NOCH FEHLT ════════════════════════════════════════════════════
///
/// Alles Drumherum: tägliche Paarauswahl, fünf Runden, Ergebniskarten,
/// Streak, Rangliste. Diese Fassung spielt eine feste Liste von Übungspaaren
/// durch ([kUebungsPaare]) und zählt dabei nichts mit — genug, um das Gefühl
/// von Regler und Auflösung zu beurteilen, bevor das Gerüst darum herum
/// gebaut wird.
class SizeItUpScreen extends StatefulWidget {
  /// Die Paare, die durchgespielt werden. Die Voreinstellung ist die
  /// ausgesuchte Übungsliste; ein Test kann eigene übergeben.
  final List<LaenderPaar> paare;

  const SizeItUpScreen({super.key, this.paare = kUebungsPaare});

  @override
  State<SizeItUpScreen> createState() => _SizeItUpScreenState();
}

class _SizeItUpScreenState extends State<SizeItUpScreen>
    with SingleTickerProviderStateMixin {
  final _skala = verhaeltnisSkala();
  final _rastung = ReglerRastung();

  Map<String, List<List<Offset>>>? _ringe;

  /// Reglerstellung als Anteil 0..1 — nicht als Verhältnis, weil die
  /// Auflösungs-Fahrt auf der POSITION laufen muss: Zwischen ×0,5 und ×4 ist
  /// der halbe Regler, zwischen ×4 und ×8 nur ein Sechstel. Auf dem Wert
  /// interpoliert sähe die Fahrt in der unteren Hälfte wie ein Sprung aus.
  double _anteil = 0.5;

  bool _bestaetigt = false;
  double? _tippAnteil;
  int _punkte = 0;

  /// Welches Paar aus [SizeItUpScreen.paare] gerade dran ist.
  int _paarIndex = 0;

  late final AnimationController _fahrt;
  Animation<double>? _fahrtAnim;

  LaenderPaar get _paar => widget.paare[_paarIndex];

  CountryRanking? _land(String iso2) =>
      countryRankings.cast<CountryRanking?>().firstWhere(
            (c) => c?.iso2 == iso2,
            orElse: () => null,
          );

  CountryRanking? get _landA => _land(_paar.$1);
  CountryRanking? get _landB => _land(_paar.$2);

  /// Das wahre Flächenverhältnis B:A aus dem Datensatz.
  double get _echtesVerhaeltnis {
    final a = _landA?.area ?? 0;
    final b = _landB?.area ?? 0;
    if (a <= 0 || b <= 0) return 1;
    return b / a;
  }

  double get _verhaeltnis => _skala.wertAn(_anteil);

  @override
  void initState() {
    super.initState();
    _fahrt = AnimationController(vsync: this, duration: kFahrtDauer);
    _laden();
  }

  @override
  void dispose() {
    _fahrt.dispose();
    super.dispose();
  }

  Future<void> _laden() async {
    final ringe = await ladeGeoRinge();
    // ERST DAS AKTUELLE PAAR, dann der Rest: Die feineren Einzeldateien sind
    // zusammen einige Megabyte, und auf das erste Bild soll niemand warten,
    // bis auch das zwölfte Paar geladen ist. Für ein Spiel, dessen ganze
    // Aussage in der Fläche liegt, ist die gröbere Weltkarte zu grob —
    // deshalb überhaupt der zweite Schritt.
    await ladeFeineUmrisse(ringe, [_paar.$1, _paar.$2]);
    if (!mounted) return;
    setState(() => _ringe = ringe);

    final rest = widget.paare
        .expand((p) => [p.$1, p.$2])
        .toSet()
        .difference({_paar.$1, _paar.$2});
    if (rest.isEmpty) return;
    await ladeFeineUmrisse(ringe, rest);
    // Neu zeichnen, damit ein schon sichtbares Paar den feineren Umriss
    // bekommt, falls es inzwischen gewechselt wurde.
    if (mounted) setState(() {});
  }

  void _ziehen(double anteil) {
    if (_bestaetigt) return;
    _rastung.ziehen(anteil: anteil);
    setState(() => _anteil = anteil);
  }

  void _bestaetigen() {
    if (_bestaetigt) return;
    knopfRueckmeldung();
    final tipp = _verhaeltnis;
    final echt = _echtesVerhaeltnis;
    final zielAnteil = _skala.positionVon(echt);
    setState(() {
      _bestaetigt = true;
      _tippAnteil = _anteil;
      _punkte = punkteFuer(tipp, echt);
    });
    _fahrtAnim = Tween<double>(begin: _anteil, end: zielAnteil)
        .animate(CurvedAnimation(parent: _fahrt, curve: kFahrtKurve))
      ..addListener(() => setState(() => _anteil = _fahrtAnim!.value));
    _fahrt.forward(from: 0);
  }

  void _naechstesPaar() {
    knopfRueckmeldung();
    _fahrt.stop();
    _fahrtAnim = null;
    _rastung.ruecksetzen();
    setState(() {
      // Rundherum, damit sich die Liste beliebig oft durchspielen lässt.
      _paarIndex = (_paarIndex + 1) % widget.paare.length;
      _bestaetigt = false;
      _tippAnteil = null;
      _punkte = 0;
      // Zurück auf ×1: Jede Runde beginnt an derselben Stelle, sonst wäre
      // die vorige Antwort ein Anhaltspunkt für die nächste.
      _anteil = 0.5;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = _landA, b = _landB;
    final ringe = _ringe;
    return Scaffold(
      backgroundColor: kHintergrund,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B3A2D),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Size It Up',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        actions: [
          // Zähler statt Fortschrittsbalken: Hier wird nichts abgeschlossen,
          // die Liste läuft im Kreis. Er sagt nur, wo man gerade ist — damit
          // sich ein auffälliges Paar beim Berichten benennen lässt.
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_paarIndex + 1} / ${widget.paare.length}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: (ringe == null || a == null || b == null)
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accentGreen))
            : Padding(
                padding: EdgeInsets.fromLTRB(_kSeitenrand, 12, _kSeitenrand,
                    untererRand(context, 16)),
                // Dasselbe Muster wie im Lernpfad-Quiz: Der Inhalt bekommt
                // mindestens die Höhe des Fensters, der Spacer verteilt den
                // Rest — und reicht die Höhe nicht, wird gescrollt statt
                // gequetscht. SchaetzBalken ist darauf ausgelegt (er misst
                // seine Breite an der eigenen RenderBox, nicht über einen
                // LayoutBuilder, der unter IntrinsicHeight nicht funktioniert).
                child: LayoutBuilder(
                  builder: (context, grenzen) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: grenzen.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            _Frage(nameA: a.name, nameB: b.name),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: (grenzen.maxWidth /
                                      _kBuehneSeitenverhaeltnis)
                                  .clamp(_kBuehneMindestHoehe, 340.0),
                              child: SizeItUpBuehne(
                                ringeA: ringe[a.iso2] ?? const [],
                                ringeB: ringe[b.iso2] ?? const [],
                                nameA: a.name,
                                nameB: b.name,
                                verhaeltnis: _verhaeltnis,
                                tipp: _tippAnteil == null
                                    ? null
                                    : _skala.wertAn(_tippAnteil!),
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: _kAbstandBuehneRegler),
                            _VerhaeltnisAnzeige(
                              verhaeltnis: _verhaeltnis,
                              bestaetigt: _bestaetigt,
                            ),
                            const SizedBox(height: 10),
                            SchaetzBalken(
                              anteil: _anteil,
                              marken: _marken(),
                              onZiehen: _bestaetigt ? null : _ziehen,
                              geraten: _tippAnteil,
                              echt: _bestaetigt
                                  ? _skala.positionVon(_echtesVerhaeltnis)
                                  : null,
                            ),
                            SizedBox(
                              height: _aufloesungsHoehe(context),
                              child: _bestaetigt
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: _Aufloesung(
                                        punkte: _punkte,
                                        tipp: _skala.wertAn(_tippAnteil ?? 0),
                                        echt: _echtesVerhaeltnis,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: _kAbstandReglerKnopf),
                            _Knopf(
                              key: const ValueKey('size_it_up_knopf'),
                      text: _bestaetigt
                                  ? t('Nächstes Paar')
                                  : t('Bestätigen'),
                              onTap:
                                  _bestaetigt ? _naechstesPaar : _bestaetigen,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  List<BalkenMarke> _marken() => [
        for (final v in reglerMarkenLang())
          BalkenMarke(_skala.positionVon(v), lang: true),
        for (final v in reglerMarkenKurz()) BalkenMarke(_skala.positionVon(v)),
      ];
}

// ── Die Frage über der Bühne ─────────────────────────────────────────────────

class _Frage extends StatelessWidget {
  final String nameA, nameB;
  const _Frage({required this.nameA, required this.nameB});

  @override
  Widget build(BuildContext context) => Text(
        t('Wie groß ist {b} im Vergleich zu {a}?', {'a': nameA, 'b': nameB}),
        textAlign: TextAlign.center,
        // Drei Zeilen: Bei Schriftskala 1,5 und zwei langen Ländernamen
        // ("Vereinigtes Königreich" gegen "Äquatorialguinea") reichen zwei
        // nicht, und die Frage endete mit drei Punkten.
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1A1A1A),
        ),
      );
}

// ── Der eingestellte Faktor ──────────────────────────────────────────────────

/// Zeigt, was gerade eingestellt ist — nicht, was richtig wäre.
///
/// Als eigene Zeile über dem Regler statt als Beschriftung am Griff: Der Griff
/// wandert, und eine mitwandernde Zahl wäre an den Rändern abgeschnitten.
class _VerhaeltnisAnzeige extends StatelessWidget {
  final double verhaeltnis;
  final bool bestaetigt;

  const _VerhaeltnisAnzeige({
    required this.verhaeltnis,
    required this.bestaetigt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      decoration: BoxDecoration(
        color: bestaetigt ? const Color(0xFFEAEAE5) : Colors.white,
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 2),
      ),
      child: Text(
        formatiereVerhaeltnis(verhaeltnis),
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1A1A1A),
          // Ziffern in fester Breite: ohne das zappelt die Pille beim Ziehen,
          // weil "1" schmaler ist als "8".
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ── Auflösung ────────────────────────────────────────────────────────────────

class _Aufloesung extends StatelessWidget {
  final int punkte;
  final double tipp, echt;

  const _Aufloesung({
    required this.punkte,
    required this.tipp,
    required this.echt,
  });

  Color get _farbe {
    if (punkte >= 90) return const Color(0xFF4A9E4A);
    if (punkte >= 70) return const Color(0xFF7CB342);
    if (punkte >= 50) return const Color(0xFFF9A825);
    if (punkte >= 30) return const Color(0xFFF57C00);
    return const Color(0xFFE53935);
  }

  @override
  Widget build(BuildContext context) {
    final faktor = fehlerFaktor(tipp, echt);
    // Unter 1,05 ist der Unterschied kleiner als die Reglerstufe — "um das
    // 1,0-fache daneben" wäre eine seltsame Art, einen Treffer zu loben.
    final text = faktor < 1.05
        ? t('Genau getroffen — {echt}', {'echt': formatiereVerhaeltnis(echt)})
        : t('Richtig wäre {echt} — du lagst um das {faktor}-fache daneben.', {
            'echt': formatiereVerhaeltnis(echt),
            'faktor': faktor.toStringAsFixed(1).replaceAll('.', ','),
          });
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t('{p} Punkte', {'p': '$punkte'}),
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: _farbe,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textMid,
          ),
        ),
      ],
    );
  }
}

// ── Knopf ────────────────────────────────────────────────────────────────────

/// Der 3D-Knopf der App — Farbe, Radius, Rand und Schattenversatz wie in
/// [ChallengeFertigButton], damit sich kein zweiter Knopf-Stil einschleicht.
class _Knopf extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _Knopf({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppTheme.accentGreen,
            borderRadius: BorderRadius.circular(50),
            border: Border.all(color: const Color(0xFF1A1A1A), width: 2.5),
            boxShadow: const [
              BoxShadow(
                  color: Color(0xFF1A1A1A),
                  offset: Offset(0, 4),
                  blurRadius: 0),
            ],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      );
}
