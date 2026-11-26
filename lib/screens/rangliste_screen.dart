import 'package:flutter/material.dart';
import '../l10n/uebersetzungen.dart';
import '../services/locale_service.dart';
import '../services/profilbild_service.dart';
import '../services/knopf_rueckmeldung.dart';
import '../services/rangliste_service.dart';
import '../theme/app_theme.dart';

const _kMonatsnamenDe = [
  'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
  'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
];
const _kMonatsnamenEn = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

enum _Challenge { schaetzen, higherlower, ranking, sizeitup }

extension _ChallengeX on _Challenge {
  String get id => switch (this) {
        _Challenge.schaetzen => 'schaetzen',
        _Challenge.higherlower => 'higherlower',
        _Challenge.ranking => 'ranking',
        _Challenge.sizeitup => 'sizeitup',
      };

  String get label => switch (this) {
        _Challenge.schaetzen => t('Schätzen'),
        _Challenge.higherlower => 'Higher/Lower',
        _Challenge.ranking => 'Ranking',
        _Challenge.sizeitup => 'Size It Up',
      };
}

class RanglisteScreen extends StatefulWidget {
  const RanglisteScreen({super.key});

  @override
  State<RanglisteScreen> createState() => _RanglisteScreenState();
}

class _RanglisteScreenState extends State<RanglisteScreen> {
  _Challenge _challenge = _Challenge.schaetzen;
  /// null als Ergebnis heisst: nicht geladen (kein Netz, Firestore-Fehler).
  late Future<List<RanglistenEintrag>?> _future;
  String? _eigenesProfilbild;

  // 14-Tage-Historie der Tages-Ranglisten.
  // Auf Mitternacht normalisiert, damit die Tage-Differenz-Vergleiche unten
  // nicht von der Tageszeit des jeweiligen DateTime.now()-Aufrufs abhängen.
  late DateTime _angezeigterTag = _heuteDatum;

  static DateTime get _heuteDatum {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get _kannZurueck => _heuteDatum.difference(_angezeigterTag).inDays < 13;
  bool get _kannVorwaerts => _angezeigterTag.isBefore(_heuteDatum);

  @override
  void initState() {
    super.initState();
    _future = _ladeAktuelle();
    ProfilbildService.getProfilbild()
        .then((pfad) => mounted ? setState(() => _eigenesProfilbild = pfad) : null);
  }

  /// null heisst: konnte nicht geladen werden (siehe [RanglisteService]).
  Future<List<RanglistenEintrag>?> _ladeAktuelle() =>
      RanglisteService.ladeTagesRangliste(_challenge.id, tag: _angezeigterTag);

  void _wechsleChallenge(_Challenge c) {
    if (_challenge == c) return;
    knopfRueckmeldung();
    setState(() {
      _challenge = c;
      _angezeigterTag = _heuteDatum;
      _future = _ladeAktuelle();
    });
  }

  void _wechsleTag(DateTime neuerTag) {
    setState(() {
      _angezeigterTag = neuerTag;
      _future = _ladeAktuelle();
    });
  }

  Future<void> _refresh() async {
    final neu = _ladeAktuelle();
    setState(() => _future = neu);
    await neu;
  }

  String get _angezeigterTagLabel {
    final diff = _heuteDatum.difference(_angezeigterTag).inDays;
    if (diff == 0) return t('Heute');
    if (diff == 1) return t('Gestern');
    final monate = LocaleService.istEnglisch ? _kMonatsnamenEn : _kMonatsnamenDe;
    final monat = monate[_angezeigterTag.month - 1];
    return LocaleService.istEnglisch
        ? '$monat ${_angezeigterTag.day}'
        : '${_angezeigterTag.day}. $monat';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kHintergrund,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Rangliste'),
                      style: const TextStyle(
                          color: Color(0xFF1A1A1A),
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(t('Wer ist der beste Geo-Profi?'),
                      style: const TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  // Row mit Expanded statt Wrap: 4 Kacheln MÜSSEN in eine
                  // Zeile passen (nicht umbrechen) — auf dem Handy war dafür
                  // v.a. "Higher/Lower" zu breit, Wrap ließ die Reihe dann in
                  // 2 Zeilen umbrechen. Jede Kachel bekommt jetzt exakt 1/4
                  // der verfügbaren Breite, der Text schrumpft bei Bedarf
                  // per FittedBox statt zu überlaufen.
                  Row(
                    children: [
                      for (final c in _Challenge.values) ...[
                        if (c != _Challenge.values.first)
                          const SizedBox(width: 6),
                        Expanded(
                          child: _ChallengePill(
                            label: c.label,
                            active: _challenge == c,
                            onTap: () => _wechsleChallenge(c),
                          ),
                        ),
                      ],
                    ],
                  ),
                  ...[
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          color: const Color(0xFF1A1A1A),
                          onPressed: _kannZurueck
                              ? () => _wechsleTag(
                                  _angezeigterTag.subtract(const Duration(days: 1)))
                              : null,
                        ),
                        Text(
                          _angezeigterTagLabel,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          color: const Color(0xFF1A1A1A),
                          onPressed: _kannVorwaerts
                              ? () => _wechsleTag(
                                  _angezeigterTag.add(const Duration(days: 1)))
                              : null,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF4A9E4A),
                onRefresh: _refresh,
                child: FutureBuilder<List<RanglistenEintrag>?>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF4A9E4A),
                            ),
                          ),
                        ],
                      );
                    }
                    // NICHT GELADEN ist etwas anderes als LEER.
                    //
                    // Vorher fing der Dienst jeden Fehler ab und gab eine
                    // leere Liste zurück — ohne Netz stand in der Rangliste
                    // "Noch keine Einträge heute, sei der Erste!". Das ist
                    // nicht nur falsch, es klingt auch wie eine Einladung,
                    // während in Wahrheit gar nichts abgefragt werden konnte.
                    if (snap.data == null) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                        children: const [_KeineVerbindung()],
                      );
                    }
                    final liste = snap.data!;
                    if (liste.isEmpty) {
                      // Bei "Heute" bleibt die "sei der Erste"-Meldung
                      // sinnvoll — bei einem vergangenen Tag wäre sie
                      // irreführend (man kann rückwirkend nicht mehr "der
                      // Erste" sein), daher dort ein neutraler Hinweis.
                      final vergangenerTag = _angezeigterTag != _heuteDatum;
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                        children: [_LeererZustand(vergangenerTag: vergangenerTag)],
                      );
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: liste.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => RangZeile(
                        eintrag: liste[i],
                        eigenesProfilbild: _eigenesProfilbild,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Challenge-Umschalter ─────────────────────────────────────────────────────

class _ChallengePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ChallengePill(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        // 44 statt 38: darunter ist die Kachel als Fingerziel zu flach. Hier
        // wächst ausnahmsweise das sichtbare Element mit — bei einer Kachel,
        // die man antippt, wäre eine unsichtbare Fläche darum seltsam.
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF4A9E4A) : const Color(0xFFEAEAE5),
          borderRadius: BorderRadius.circular(12),
        ),
        // FittedBox statt fixer Schriftgröße: bei 4 Kacheln in einer Reihe
        // (Row+Expanded) auf einem schmalen Handyscreen reicht der Platz
        // für "Higher/Lower" bei fixem fontSize nicht immer — FittedBox
        // schrumpft den Text stattdessen leicht statt ihn abzuschneiden.
        // Feste Höhe auf dem Container (statt intrinsisch aus dem Inhalt
        // abgeleitet): ohne sie wurde die "Higher/Lower"-Kachel sichtbar
        // kleiner als die anderen drei, weil FittedBox in der unbegrenzten
        // Höhen-Achse proportional zum (stärkeren) Skalierungsfaktor des
        // längeren Texts mitschrumpft.
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF888888),
                  fontSize: 13,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Ranglisten-Zeile ─────────────────────────────────────────────────────────

/// Fläche der eigenen Zeile in der Rangliste.
///
/// Bisher stand hier 0xFFF0F8F0 — bei 240/248/240 acht Stufen von Weiß
/// entfernt und damit auf einem Handy-Display praktisch unsichtbar. Jetzt der
/// helle Erfolgston der App (dieselbe Fläche, die eine richtige Antwort im
/// Quiz hinterlegt): deutlich genug, um die eigene Zeile beim Überfliegen zu
/// finden, und immer noch so blass, dass die Liste nicht zerreißt.
const Color _kEigeneZeile = Color(0xFFE8F5E9);

/// Eine Zeile der Rangliste.
///
/// Öffentlich, damit ein Test sie in den engen Fällen bauen kann — 320 px
/// Breite bei Schriftskala 1,5, deutsch und englisch. Der ganze Screen liesse
/// sich dafür nicht heranziehen: Er hängt an Firestore.
class RangZeile extends StatelessWidget {
  final RanglistenEintrag eintrag;
  final String? eigenesProfilbild;

  const RangZeile({
    super.key,
    required this.eintrag,
    this.eigenesProfilbild,
  });

  Color? get _rangFarbe => switch (eintrag.rang) {
        1 => const Color(0xFFF9A825),
        2 => const Color(0xFFB0BEC5),
        3 => const Color(0xFFA1887F),
        _ => null,
      };

  String? get _profilbildPfad =>
      eintrag.istIch ? (eigenesProfilbild ?? eintrag.profilbildPfad) : eintrag.profilbildPfad;

  @override
  Widget build(BuildContext context) {
    final hervorgehoben = eintrag.istIch;
    final rangFarbe = _rangFarbe;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: hervorgehoben ? _kEigeneZeile : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hervorgehoben
              ? const Color(0xFF4A9E4A)
              : const Color(0xFF1A1A1A),
          width: hervorgehoben ? 2.0 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF1a1a1a),
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      // ══ WARUM HIER EIN LayoutBuilder STEHT ════════════════════════════════
      //
      // Bei 320 px Breite und Schriftskala 1,5 lief die Zeile über: Der Wert
      // rechts ist ein gewöhnliches, nicht schrumpfbares Kind der Row und
      // wächst mit der Schrift mit — ein langer Wert misst dann gut 140 px. Zusammen
      // mit Rangnummer und Profilbild bleibt für den Namen nichts mehr, und
      // die letzten 1,9 px landeten im gelb-schwarzen Balken.
      //
      // Der Name allein kann das nicht auffangen: Er ist schon auf 0 px
      // geschrumpft, bevor es überläuft. Also bekommt der Wert eine Obergrenze
      // — und die hängt an der tatsächlichen Zeilenbreite, nicht an einer
      // festen Zahl. Auf einem normalen Telefon liegt sie weit über dem, was
      // der Wert braucht; dort ändert sich nichts.
      child: LayoutBuilder(builder: (context, mass) {
        final wertMax =
            (mass.maxWidth - _kZeileFest - _kNameMin).clamp(60.0, 1000.0);
        return Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '#${eintrag.rang}',
              style: TextStyle(
                fontSize: eintrag.rang == 1 ? 17 : 14,
                fontWeight: FontWeight.w900,
                color: rangFarbe ?? const Color(0xFF1A1A1A),
              ),
            ),
          ),
          _ProfilbildIcon(pfad: _profilbildPfad),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              eintrag.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
          // Verkleinert sich nur, wenn die Zeile es verlangt — siehe den
          // LayoutBuilder oben. Rechtsbündig, damit die Zahlen aller Zeilen
          // untereinander stehen bleiben.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wertMax),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${eintrag.wert}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ),
          ),
        ],
        );
      }),
    );
  }
}

/// Was in einer Ranglisten-Zeile links vom Namen fest steht: Rangnummer,
/// Profilbild und der Abstand dazwischen.
const double _kZeileFest = 36 + _kProfilbildGroesse + 8;

/// Was dem Namen mindestens bleiben soll. Weniger, und die Zeile zeigt nur
/// noch drei Punkte statt eines Namens — dann ist der Wert daneben zwar
/// vollständig, aber niemand weiss mehr, zu wem er gehört.
const double _kNameMin = 40;

// ── Profilbild-Icon ────────────────────────────────────────────────────────────

/// Durchmesser des Profilbilds in einer Ranglisten-Zeile.
///
/// Die Zeile hat keine feste Höhe — sie richtet sich nach ihrem höchsten
/// Kind, und das ist genau dieses Bild. Ein größerer Wert macht die Zeile
/// also von selbst höher; Name und Wert daneben rücken entsprechend zusammen.
///
/// 46,2 statt der bisherigen 42 — Faktor 1,1.
const double _kProfilbildGroesse = 46.2;

/// Ersatz-Symbol und Innenabstand als Anteil des Durchmessers, damit beides
/// bei einer Größenänderung nicht einzeln nachgezogen werden muss.
const double _kPlatzhalterAnteil = 0.64;
const double _kBildInnenrand = 0.107;

/// Feiner Ring um das Profilbild.
///
/// Er trennt das Bild von der weißen Zeile — ohne ihn verschwimmt ein helles
/// Profilbild mit dem Hintergrund. Bewusst eine Haarlinie in demselben hellen
/// Grau, das die App für ruhige Kanten benutzt, und KEIN dunkler Rahmen: Die
/// Zeile hat bereits einen, ein zweiter darin wirkte verschachtelt.
///
/// Als foregroundDecoration, nicht als decoration: Eine Hintergrund-
/// Umrandung läge unter dem Bild und das ClipOval schnitte sie weg.
const double _kRingBreite = 1.5;
const Color _kRingFarbe = Color(0xFFD0D0CB);

class _ProfilbildIcon extends StatelessWidget {
  final String? pfad;
  const _ProfilbildIcon({required this.pfad});

  static const _platzhalter = Icon(Icons.person,
      size: _kProfilbildGroesse * _kPlatzhalterAnteil,
      color: Color(0xFF888888));

  @override
  Widget build(BuildContext context) {
    final pfad = this.pfad;
    return Container(
      width: _kProfilbildGroesse,
      height: _kProfilbildGroesse,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _kRingFarbe, width: _kRingBreite),
      ),
      child: pfad == null
          ? _platzhalter
          : ClipOval(
              child: ProfilbildService.istWeitformat(pfad)
                  // Siehe profil_screen.dart: BoxFit.cover schnitt bei
                  // "winken" die Hand ab, contain+Skalierung zeigt sie
                  // vollständig.
                  ? Transform.scale(
                      scale: ProfilbildService.kWeitformatFaktor,
                      child: Image.asset(pfad,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => _platzhalter),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(
                          _kProfilbildGroesse * _kBildInnenrand),
                      child: Image.asset(pfad,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => _platzhalter),
                    ),
            ),
    );
  }
}

// ── Leerzustand ───────────────────────────────────────────────────────────────

/// Dieselbe Karte wie [_LeererZustand], aber für den Fall, dass die Liste gar
/// nicht abgefragt werden konnte. Der Hinweis auf das Herunterziehen ist
/// wichtig: Der [RefreshIndicator] liegt darüber, man sieht ihm nur nicht an,
/// dass er hier der Weg zurück ist.
class _KeineVerbindung extends StatelessWidget {
  const _KeineVerbindung();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEAEAE5),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      child: Column(
        children: [
          const Text('📡', style: TextStyle(fontSize: 28)),
          const SizedBox(height: 12),
          Text(
            t('Rangliste nicht erreichbar'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF1A1A1A),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t('Prüf deine Verbindung und zieh die Liste nach unten.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF888888),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeererZustand extends StatelessWidget {
  final bool vergangenerTag;
  const _LeererZustand({this.vergangenerTag = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEAEAE5),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      child: Column(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 28)),
          const SizedBox(height: 12),
          Text(
            vergangenerTag
                ? t('Keine Daten für diesen Tag')
                : t('Noch keine Einträge heute — sei der Erste!'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Color(0xFF1A1A1A),
                fontSize: 14,
                fontWeight: FontWeight.w800,
                height: 1.4),
          ),
        ],
      ),
    );
  }
}
