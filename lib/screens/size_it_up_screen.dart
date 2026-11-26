import 'package:flutter/material.dart';

import '../data/country_rankings.dart';
import '../l10n/uebersetzungen.dart';
import '../services/abzeichen_service.dart';
import '../services/challenge_ergebnis_service.dart';
import '../services/challenge_panel_signal.dart';
import '../services/challenge_rekord_service.dart';
import '../services/daily_challenge.dart';
import '../services/daily_resume_service.dart';
import '../services/geo_umrisse.dart';
import '../services/knopf_rueckmeldung.dart';
import '../services/rangliste_service.dart';
import '../services/regler_rastung.dart';
import '../services/size_it_up.dart';
import '../services/size_it_up_tagespaare.dart';
import '../theme/app_theme.dart';
import '../theme/systemrand.dart';
import '../widgets/abzeichen_popup.dart';
import '../widgets/app_knopf.dart';
import '../widgets/challenge_fertig_button.dart';
import '../widgets/ergebnis_karten.dart';
import '../widgets/flaggen_widget.dart' show zeigeFlagge;
import '../widgets/rangliste_ergebnis_karte.dart';
import '../widgets/schaetz_balken.dart';
import '../widgets/schaetz_ergebnis.dart';
import '../widgets/size_it_up_buehne.dart';
import '../widgets/spiel_erklaerung.dart';

// ── Kennungen ────────────────────────────────────────────────────────────────

/// Die ID der Tages-Challenge (Erledigt-Marke, Rekord, Serie, Zwischenstand).
const String kSizeItUpId = 'size_it_up';

/// Die ID in der Tagesrangliste (ranglisten/{id}/{tag}/{uid}). Eigene
/// Schreibweise wie bei den anderen ('schaetzen', 'higherlower', 'ranking').
const String kSizeItUpRanglisteId = 'sizeitup';

/// Die Farbe der Challenge — dieselbe, die vorher das Portfolio trug, damit
/// die Übersicht ihr Farbbild behält.
const Color kSizeItUpFarbe = Color(0xFF4A90D9);

/// Höchstpunktzahl einer Runde: fünf Paare zu je 100.
const int _kMaxPunkte = kSizeItUpRunden * kMaxPunkteProRunde;

// ── Maße ─────────────────────────────────────────────────────────────────────
//
// Leitgröße ist die Höhe der Bühne; der Rest der Spalte hängt an ihr. Die
// Seitenränder bleiben absolut — die gehören zum Bildschirm, nicht zur Figur.

const double _kSeitenrand = 16;

/// Die Bühne bekommt, was übrig bleibt — über [Expanded], nicht über einen
/// Anteil der Bildschirmhöhe. Ein fester Anteil lief auf 320×568 über.
const double _kAbstandBuehneRegler = 16;
const double _kAbstandReglerKnopf = 14;

/// Kleinste Höhe, bei der die Bühne noch spielbar ist. Darunter scrollt die
/// Spalte, statt die Bühne zu einem Streifen zu quetschen.
const double _kBuehneMindestHoehe = 190;

/// Höhe des Auflösungs-Bereichs — RESERVIERT, auch bevor es etwas aufzulösen
/// gibt. Erschiene sie erst beim Bestätigen, schrumpfte die Bühne genau in
/// dem Moment, in dem der Spieler auf die Auflösung schaut.
///
/// 78: Punkte und darunter EINE Zeile ("Deine Wahl" und "Richtig"
/// nebeneinander). Mit den beiden Angaben untereinander waren es 100.
double _aufloesungsHoehe(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(78);

// ── Ergebnis einer Runde ─────────────────────────────────────────────────────

class _RundenErgebnis {
  final String isoA;
  final String isoB;
  final double echt;
  final double tipp;
  final int punkte;

  const _RundenErgebnis({
    required this.isoA,
    required this.isoB,
    required this.echt,
    required this.tipp,
    required this.punkte,
  });

  Map<String, dynamic> toJson() => {
        'a': isoA,
        'b': isoB,
        'echt': echt,
        'tipp': tipp,
        'punkte': punkte,
      };

  static _RundenErgebnis fromJson(Map<String, dynamic> j) => _RundenErgebnis(
        isoA: j['a'] as String,
        isoB: j['b'] as String,
        echt: (j['echt'] as num).toDouble(),
        tipp: (j['tipp'] as num).toDouble(),
        punkte: j['punkte'] as int,
      );
}

CountryRanking? _land(String iso2) {
  for (final c in countryRankings) {
    if (c.iso2 == iso2) return c;
  }
  return null;
}

// ── Screen ───────────────────────────────────────────────────────────────────

/// Size It Up — die Tages-Challenge.
///
/// ══ DAS SPIEL ══════════════════════════════════════════════════════════════
///
/// Links steht Land A, rechts Land B. Der Regler bestimmt, wie groß B im
/// Vergleich zu A gezeichnet wird; der Spieler stellt ein, wie groß er B für
/// WIRKLICH hält. Beide teilen sich die Bühne — wächst B, rückt A optisch
/// zurück —, ihr Flächenverhältnis ist aber immer genau der Reglerwert. Nach
/// dem Bestätigen fährt B auf seine wahre Größe, und der Tipp bleibt als
/// gedämpfter Umriss stehen.
///
/// ══ DIE TAGESRUNDE ═════════════════════════════════════════════════════════
///
/// Fünf Paare, für alle Spieler dieselben ([sizeItUpTagespaare]). Punkte wie
/// beim großen Schätzen (bis 100 je Paar), Rekord, Serie, Tagesrangliste und
/// Abzeichen laufen über dieselben Dienste wie bei den anderen Challenges.
/// Wer mittendrin aufhört, macht beim nächsten Öffnen dort weiter.
class SizeItUpScreen extends StatefulWidget {
  /// Zeigt nur das heute schon erspielte Ergebnis, ohne neue Runde — für
  /// "Ergebnis ansehen" im Start-Screen.
  final bool nurAnsicht;

  /// NUR FÜR TESTS: feste Paare statt der Tagespaare. Mit eigenen Paaren
  /// wird nichts gespeichert — kein Zwischenstand, kein Ergebnis, keine
  /// Rangliste.
  final List<LaenderPaar>? paare;

  /// Wo der Regler beim Öffnen steht. Im Spiel immer ×1; ein Bildtest stellt
  /// damit ein bestimmtes Verhältnis ein, ohne den Regler ziehen zu müssen.
  final double startVerhaeltnis;

  const SizeItUpScreen({
    super.key,
    this.nurAnsicht = false,
    this.paare,
    this.startVerhaeltnis = 1,
  });

  @override
  State<SizeItUpScreen> createState() => _SizeItUpScreenState();
}

class _SizeItUpScreenState extends State<SizeItUpScreen>
    with SingleTickerProviderStateMixin {
  final _skala = verhaeltnisSkala();
  final _rastung = ReglerRastung();

  late final List<LaenderPaar> _paare =
      widget.paare ?? sizeItUpTagespaare(DateTime.now());

  /// Echte Tagesrunde — oder ein Test mit festen Paaren, der nichts speichert.
  bool get _echt => widget.paare == null;

  Map<String, List<List<Offset>>>? _ringe;

  /// Reglerstellung als Anteil 0..1 — nicht als Verhältnis, weil die
  /// Auflösungs-Fahrt auf der POSITION laufen muss.
  late double _anteil = _skala.positionVon(widget.startVerhaeltnis);

  int _idx = 0;
  bool _bestaetigt = false;
  double? _tippAnteil;
  int _punkte = 0;
  int _gesamt = 0;
  bool _fertig = false;
  bool _neuerRekord = false;
  final List<_RundenErgebnis> _ergebnisse = [];

  late final AnimationController _fahrt;
  Animation<double>? _fahrtAnim;

  LaenderPaar get _paar => _paare[_idx];
  double get _echtesVerhaeltnis => paarVerhaeltnis(_paar);
  double get _verhaeltnis => _skala.wertAn(_anteil);

  @override
  void initState() {
    super.initState();
    _fahrt = AnimationController(vsync: this, duration: kFahrtDauer);
    if (widget.nurAnsicht) {
      _ladeHeutigesErgebnis();
    } else {
      _ladeZwischenstand().then((_) => _ladeUmrisse());
    }
  }

  @override
  void dispose() {
    _fahrt.dispose();
    super.dispose();
  }

  // ── Laden und Speichern ─────────────────────────────────────────────────

  Future<void> _ladeHeutigesErgebnis() async {
    final heute =
        await ChallengeRekordService.getHeutigePunkte(kSizeItUpId) ?? 0;
    final detail = await ChallengeErgebnisService.laden(kSizeItUpId);
    final roh = (detail?['ergebnisse'] as List<dynamic>?) ?? [];
    if (!mounted) return;
    setState(() {
      _gesamt = heute;
      _ergebnisse
        ..clear()
        ..addAll(roh.map(
            (e) => _RundenErgebnis.fromJson(e as Map<String, dynamic>)));
      _fertig = true;
    });
  }

  Future<void> _ladeZwischenstand() async {
    if (!_echt) return;
    final stand = await DailyResumeService.laden(kSizeItUpId);
    if (stand == null) return;
    final idx = stand['idx'] as int? ?? 0;
    if (idx <= 0 || idx >= _paare.length) return;
    final roh = (stand['ergebnisse'] as List<dynamic>?) ?? [];
    if (!mounted) return;
    setState(() {
      _idx = idx;
      _gesamt = stand['gesamt'] as int? ?? 0;
      _ergebnisse
        ..clear()
        ..addAll(roh.map(
            (e) => _RundenErgebnis.fromJson(e as Map<String, dynamic>)));
    });
  }

  Future<void> _ladeUmrisse() async {
    final ringe = await ladeGeoRinge();
    // ERST DAS AKTUELLE PAAR, dann der Rest: Die feineren Einzeldateien sind
    // zusammen einige Megabyte, und auf das erste Bild soll niemand warten.
    await ladeFeineUmrisse(ringe, [_paar.$1, _paar.$2]);
    if (!mounted) return;
    setState(() => _ringe = ringe);
    final rest = _paare
        .expand((p) => [p.$1, p.$2])
        .toSet()
        .difference({_paar.$1, _paar.$2});
    if (rest.isEmpty) return;
    await ladeFeineUmrisse(ringe, rest);
    if (mounted) setState(() {});
  }

  Future<void> _zwischenstandSpeichern() async {
    if (!_echt) return;
    await DailyResumeService.speichern(kSizeItUpId, {
      'idx': _idx,
      'gesamt': _gesamt,
      'ergebnisse': _ergebnisse.map((e) => e.toJson()).toList(),
    });
  }

  /// Die Runde ist zu Ende — dieselbe Reihenfolge wie beim großen Schätzen:
  /// erst alles speichern, dann die Abzeichen, dann das Ergebnis.
  Future<void> _abschliessen() async {
    if (_echt) {
      _neuerRekord =
          await ChallengeRekordService.setzeFallsBesser(kSizeItUpId, _gesamt);
      await ChallengeRekordService.speichereHeutigePunkte(kSizeItUpId, _gesamt);
      await ChallengeRekordService.summeErhoehen(
          kSizeItUpId, _gesamt.toDouble());
      await RanglisteService.ergebnisSpeichernMitBereinigung(
        challengeId: kSizeItUpRanglisteId,
        wert: _gesamt,
      );
      await DailyChallenge.markDone(kSizeItUpId);
      await DailyResumeService.loeschen(kSizeItUpId);
      await ChallengeErgebnisService.speichern(kSizeItUpId, {
        'ergebnisse': _ergebnisse.map((e) => e.toJson()).toList(),
      });
      final neueAbzeichen = await AbzeichenService.pruefeNachChallengeAbschluss(
        heutePerfekt: _gesamt >= _kMaxPunkte,
        neuerRekordHeute: _neuerRekord,
      );
      if (mounted && neueAbzeichen.isNotEmpty) {
        await AbzeichenPopup.zeigen(context, neueAbzeichen);
      }
    }
    if (!mounted) return;
    setState(() => _fertig = true);
  }

  // ── Spiel ───────────────────────────────────────────────────────────────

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
    final punkte = punkteFuer(tipp, echt);
    setState(() {
      _bestaetigt = true;
      _tippAnteil = _anteil;
      _punkte = punkte;
      _gesamt += punkte;
      _ergebnisse.add(_RundenErgebnis(
        isoA: _paar.$1,
        isoB: _paar.$2,
        echt: echt,
        tipp: tipp,
        punkte: punkte,
      ));
    });
    _fahrtAnim = Tween<double>(begin: _anteil, end: _skala.positionVon(echt))
        .animate(CurvedAnimation(parent: _fahrt, curve: kFahrtKurve))
      ..addListener(() => setState(() => _anteil = _fahrtAnim!.value));
    _fahrt.forward(from: 0);
  }

  Future<void> _weiter() async {
    knopfRueckmeldung();
    if (_idx + 1 >= _paare.length) {
      await _abschliessen();
      return;
    }
    _fahrt.stop();
    _fahrtAnim = null;
    _rastung.ruecksetzen();
    setState(() {
      _idx++;
      _bestaetigt = false;
      _tippAnteil = null;
      _punkte = 0;
      // Zurück auf ×1: Jede Runde beginnt an derselben Stelle, sonst wäre
      // die vorige Antwort ein Anhaltspunkt für die nächste.
      _anteil = 0.5;
    });
    _zwischenstandSpeichern();
  }

  // ── Aufbau ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kHintergrund,
      appBar: AppBar(
        backgroundColor: kHintergrund,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1A1A1A)),
          onPressed: () => ChallengePanelSignal.zurueckZumPanel(context),
        ),
        // Wie beim großen Schätzen: während der Runde nur die Punktzahl, auf
        // dem Ergebnis-Schirm der Spielname.
        title: _fertig
            ? const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Size It Up',
                  maxLines: 1,
                  style: TextStyle(
                    color: Color(0xFF1A1A1A),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : (_gesamt > 0
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      t('{n} Pkt.', {'n': '$_gesamt'}),
                      maxLines: 1,
                      style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : null),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ErklaerungButton(
              titel: t('Size It Up — Spielregeln'),
              farbe: kSizeItUpFarbe,
              abschnitte: sizeItUpSpielregeln(),
            ),
          ),
        ],
      ),
      body: _fertig ? _buildErgebnis() : _buildSpiel(context),
    );
  }

  Widget _buildSpiel(BuildContext context) {
    final a = _land(_paar.$1), b = _land(_paar.$2);
    final ringe = _ringe;
    if (ringe == null || a == null || b == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.accentGreen));
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            _kSeitenrand, 4, _kSeitenrand, untererRand(context, 16)),
        // Dasselbe Muster wie im Lernpfad-Quiz: Der Inhalt bekommt
        // mindestens die Höhe des Fensters, die Bühne den Rest — und reicht
        // die Höhe nicht, wird gescrollt statt gequetscht.
        child: LayoutBuilder(
          builder: (context, grenzen) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: grenzen.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    _Fortschritt(aktuell: _idx, gesamt: _paare.length),
                    const SizedBox(height: 4),
                    // DIE BÜHNE NIMMT DEN GANZEN FREIEN RAUM. Die Mindesthöhe
                    // steckt im ConstrainedBox, damit sie sich auch bei
                    // IntrinsicHeight meldet.
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                            minHeight: _kBuehneMindestHoehe),
                        // VOLLE BILDSCHIRMBREITE: Bei breiten Paaren ist die
                        // Breite die Grenze — jeder Pixel macht beide Umrisse
                        // größer.
                        child: OverflowBox(
                          minWidth: grenzen.maxWidth + 2 * _kSeitenrand,
                          maxWidth: grenzen.maxWidth + 2 * _kSeitenrand,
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
                      ),
                    ),
                    const SizedBox(height: _kAbstandBuehneRegler),
                    // Nach dem Bestätigen bleibt hier der TIPP stehen, nicht
                    // die fahrende Wahrheit.
                    _VerhaeltnisAnzeige(
                      verhaeltnis: _tippAnteil == null
                          ? _verhaeltnis
                          : _skala.wertAn(_tippAnteil!),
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
                          ? Center(
                              child: SchaetzErgebnis(
                                punkte: _punkte,
                                richtig:
                                    formatiereVerhaeltnis(_echtesVerhaeltnis),
                                deinTipp: formatiereVerhaeltnis(
                                    _skala.wertAn(_tippAnteil!)),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: _kAbstandReglerKnopf),
                    AppKnopf(
                      key: const ValueKey('size_it_up_knopf'),
                      text: !_bestaetigt
                          ? t('Bestätigen')
                          : _idx + 1 >= _paare.length
                              ? t('Ergebnis anzeigen')
                              : t('Weiter →'),
                      onTap: _bestaetigt ? _weiter : _bestaetigen,
                    ),
                  ],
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

  // ── Ergebnis ────────────────────────────────────────────────────────────

  Widget _buildErgebnis() {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              children: [
                const SizedBox(height: 8),
                RanglisteErgebnisKarte(
                  challengeId: kSizeItUpRanglisteId,
                  eigenerWert: _gesamt,
                  punkteLabel: t('Gesamtpunktzahl'),
                  farbe: kSizeItUpFarbe,
                  punkteAnzeige: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '$_gesamt',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const TextSpan(
                          text: ' / $_kMaxPunkte',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB0AEA8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Divider(color: Color(0xFFD0CEC8)),
          ),
          const SizedBox(height: 4),
          // Der Verlauf als wischbarer Kartenstapel — dieselbe Bauform wie
          // bei den anderen Tages-Challenges (siehe ergebnis_karten.dart).
          Expanded(
            child: _ergebnisse.isEmpty
                ? const SizedBox.shrink()
                : Builder(builder: (context) {
                    final proKarte = wischZeilenProKarte(context,
                        zeilenHoehe: 56, abzugOben: 230);
                    final gruppen = <List<_RundenErgebnis>>[];
                    for (var i = 0; i < _ergebnisse.length; i += proKarte) {
                      gruppen.add(_ergebnisse.sublist(
                          i,
                          i + proKarte > _ergebnisse.length
                              ? _ergebnisse.length
                              : i + proKarte));
                    }
                    return WischKartenStapel(
                      karten: [
                        for (final gruppe in gruppen)
                          (context, hoehe) => WischKarte(
                                innenrand:
                                    const EdgeInsets.fromLTRB(14, 6, 14, 6),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final e in gruppe)
                                      _ErgebnisZeile(ergebnis: e),
                                  ],
                                ),
                              ),
                      ],
                    );
                  }),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ChallengeFertigButton(
              onTap: () => ChallengePanelSignal.zurueckZumPanel(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Die Spielregeln — eine Funktion statt einer Konstante, weil die Texte
/// durch t() laufen und die Sprache sich zur Laufzeit ändern kann. Auch vom
/// Start-Screen genutzt.
List<String> sizeItUpSpielregeln() => [
      t('Du siehst zwei Länder nebeneinander. Links steht das Land, mit dem '
          'verglichen wird, rechts das Land, dessen Größe du schätzt.'),
      t('Zieh den Regler, bis das rechte Land so groß ist, wie du es im '
          'Vergleich zum linken für richtig hältst — ×2 heißt doppelt so '
          'groß, ×0,5 halb so groß.'),
      t('Nach dem Bestätigen wächst oder schrumpft das Land auf seine echte '
          'Fläche. Dein Tipp bleibt als Umriss stehen.'),
      t('Je näher du am echten Verhältnis liegst, desto mehr Punkte gibt es — '
          'bis zu 100 je Paar. Halb so groß statt doppelt so groß ist dabei '
          'gleich weit daneben wie doppelt statt halb.'),
      t('Jeden Tag gibt es fünf neue Paare, für alle Spieler dieselben.'),
    ];

// ── Fortschritt ──────────────────────────────────────────────────────────────

class _Fortschritt extends StatelessWidget {
  final int aktuell;
  final int gesamt;

  const _Fortschritt({required this.aktuell, required this.gesamt});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: List.generate(gesamt, (i) {
            final farbe = i < aktuell
                ? const Color(0xFF4A9E4A)
                : i == aktuell
                    ? const Color(0xFF4A9E4A).withValues(alpha: 0.4)
                    : const Color(0xFFD0D0CB);
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                height: 5,
                decoration: BoxDecoration(
                  color: farbe,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Text(
          t('Paar {a} von {b}', {'a': '${aktuell + 1}', 'b': '$gesamt'}),
          style: const TextStyle(
            color: Color(0xFF888888),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ── Der eingestellte Faktor ──────────────────────────────────────────────────

/// Zeigt, was gerade eingestellt ist — nicht, was richtig wäre.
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
          // Ziffern in fester Breite: ohne das zappelt die Pille beim Ziehen.
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ── Eine Zeile im Ergebnis ───────────────────────────────────────────────────

/// "🇫🇷 Frankreich zu 🇩🇪 Deutschland — Richtig ×1,54 · Deine Wahl ×1,2 — 72".
///
/// Gleich hoch wie die Zeilen beim großen Schätzen (rund 56 px), damit alle
/// fünf Paare auf eine Karte passen.
class _ErgebnisZeile extends StatelessWidget {
  final _RundenErgebnis ergebnis;

  const _ErgebnisZeile({required this.ergebnis});

  Color get _farbe {
    final p = ergebnis.punkte;
    if (p >= 90) return const Color(0xFF4A9E4A);
    if (p >= 70) return const Color(0xFF7CB342);
    if (p >= 50) return const Color(0xFFF9A825);
    if (p >= 30) return const Color(0xFFF57C00);
    return const Color(0xFFE53935);
  }

  @override
  Widget build(BuildContext context) {
    final a = _land(ergebnis.isoA), b = _land(ergebnis.isoB);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          // B zuerst: B ist das geschätzte Land, A der Bezug.
          zeigeFlagge(ergebnis.isoB, width: 30, height: 20, borderRadius: 3),
          const SizedBox(width: 4),
          zeigeFlagge(ergebnis.isoA, width: 22, height: 15, borderRadius: 2),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('{b} zu {a}', {
                    'b': b?.name ?? ergebnis.isoB,
                    'a': a?.name ?? ergebnis.isoA,
                  }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF1A1A1A),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${t('Richtig:')} ${formatiereVerhaeltnis(ergebnis.echt)}'
                    '  ·  ${t('Deine Wahl:')} '
                    '${formatiereVerhaeltnis(ergebnis.tipp)}',
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFF888888),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${ergebnis.punkte}',
            style: TextStyle(
              color: _farbe,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
