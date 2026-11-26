import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../l10n/uebersetzungen.dart';
import '../services/fortschritt_service.dart';
import '../services/streak_ziel_service.dart';
import 'streak_flamme.dart';

// ── Maße ─────────────────────────────────────────────────────────────────────
//
// Leitgröße ist der Seitenrand; alles andere ist bewusst absolut, weil dieses
// Overlay Bildschirm-Chrome ist und nicht an einer Figur hängt.
const double _kSeitenrand = 32;
const double _kSeitenrandSenkrecht = 40;

const _textDark = Color(0xFF1A1A1A);
const _karte = Color(0xFFFFFDF7);

/// Erklär-Overlay der App: Symbol, Überschrift, ein paar Absätze, unten ein
/// Knopf zum Schließen.
///
/// Genutzt für die Sterne im grünen Kopfbereich UND für die ausführlichen
/// Modus-Anleitungen im Lernpfad. Die lagen vorher in einem schlichten
/// Bottom-Sheet mit X-Symbol; sie sehen jetzt aus wie alles andere
/// Erklärende in der App, mit dem Emoji ihrer Station davor. (Die Serie hat
/// eine eigene Ansicht mit Kalender, siehe [zeigeStreakErklaerung].)
///
/// Bewusst ein Dialog und kein Bottom-Sheet: ein Sheet über den halben
/// Bildschirm ist für ein paar Sätze zu viel Aufhebens.
Future<void> zeigeKennzahlErklaerung(
  BuildContext context, {
  required String symbol,
  required String titel,
  required List<String> absaetze,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => GestureDetector(
      // Antippen irgendwo schliesst — dasselbe Verhalten wie beim
      // Kategorien-Overlay im Quiz, damit sich Overlays der App gleich
      // anfühlen.
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(ctx).pop(),
      child: Dialog(
        backgroundColor: Colors.transparent,
        // Auch senkrecht ein Rand: die längsten Modus-Anleitungen (Länder-
        // Ranking, Nachbarschafts-Kette) füllen den Dialog sonst bis an die
        // Bildschirmkante.
        insetPadding: const EdgeInsets.symmetric(
          horizontal: _kSeitenrand,
          vertical: _kSeitenrandSenkrecht,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: _kartenStil,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(symbol, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      titel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Scrollbar, aber nur wenn nötig: bei drei Sätzen ändert sich
              // nichts, bei einer vierteiligen Modus-Anleitung auf einem
              // schmalen Schirm rollt der Text, während Überschrift und Knopf
              // stehen bleiben — sonst schöbe der Text den Knopf aus dem Bild.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final absatz in absaetze)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            absatz,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _textDark,
                              height: 1.45,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerRight,
                child: _TextKnopf(
                  text: t('Alles klar'),
                  onTap: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Die Karte beider Overlays: helle Fläche, Tintenrand, harter Schatten.
final _kartenStil = BoxDecoration(
  color: _karte,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: _textDark, width: 2),
  boxShadow: const [
    BoxShadow(color: _textDark, offset: Offset(0, 4), blurRadius: 0),
  ],
);

/// Was ein Stern ist, woher er kommt und wofür er gut ist.
///
/// [gesamtSterne] ist die im ganzen Lernpfad erreichbare Zahl. Sie wird
/// hereingereicht statt hier berechnet, damit diese Datei nichts über den
/// Aufbau des Lernpfads wissen muss.
Future<void> zeigeSterneErklaerung(BuildContext context, int gesamtSterne) {
  return zeigeKennzahlErklaerung(
    context,
    symbol: '⭐',
    titel: t('Deine Sterne'),
    absaetze: [
      t('Jede Frage, die du zum ersten Mal richtig beantwortest, gibt einen '
          'Stern. Dieselbe Frage noch einmal richtig zu beantworten gibt '
          'keinen weiteren — Sterne zeigen also, wie viel du schon kannst.'),
      t('Mit Sternen schaltest du im Profil neue Profilbilder frei. Sie '
          'werden dabei abgezogen, dein Gesamtstand oben bleibt aber stehen.'),
      t('Im ganzen Lernpfad sind {n} Sterne zu holen.', {'n': '$gesamtSterne'}),
    ],
  );
}

// ══ DIE SERIEN-ANSICHT ════════════════════════════════════════════════════
//
// Geöffnet über die Flamme in der Lernpfad-Kopfleiste und die Streak-Kachel
// im Profil. Früher drei Erklärabsätze; jetzt das, was man sehen will:
//
//         🔥12               die Serie, als Mittelpunkt
//      Dein Ziel   12 / 14 Tage   (nur mit gesetztem Ziel)
//      ▬▬▬▬▬▬▬▬▬▬░░
//      Mo Di Mi Do Fr Sa So
//      ░  ░  ▓▓▓▓▓▓▓▓  ░  ░   fünf Wochen, heute in der letzten Zeile
//
// Die gespielten Tage einer Woche verschmelzen zu einem Band: Eine Serie
// liest sich als durchgehende Linie, jede Lücke als Bruch darin. Ziffern
// statt Flamme oder Haken in jeder Zelle — 35 kleine Symbole wären
// unruhig, und die Ziffer sagt, welcher Tag es war.
//
// Das Ziel wird HIER geladen, nicht von aussen hereingereicht: Es gibt zwei
// Stellen, die diese Ansicht öffnen, und die eine, an der man es vergässe,
// zeigte stillschweigend kein Ziel an.

/// Ton der Flamme — dieselbe Farbe wie die Zahl in der Flamme
/// (streak_flamme.dart). Ziel-Balken und erreichtes Ziel.
const _kFlammenTon = Color(0xFFB34700);

/// Füllung gespielter Tage: ein helleres Orange als [_kFlammenTon], damit
/// fünf Wochen Band nicht braun und schwer wirken. Ziffern darauf weiss.
const _kGespieltFlaeche = Color(0xFFE8711C);

/// Leere Tage: die Kartenfarbe der App, Ziffern im Sekundärgrau.
const _kLeerFlaeche = Color(0xFFEAEAE5);
const _kGrau = Color(0xFF888888);

const _kZielSpur = Color(0xFFE0DED4);
const double _kZielBalkenHoehe = 6;

/// Größe der Flamme mit der Serienzahl darin — an der Schirmhöhe bemessen.
/// Auf 320 x 480 bei Schriftskala 1,5 ist jede Zeile knapp; dort gibt die
/// Flamme nach, nicht der Kalender.
const double _kFlammeAnteil = 0.13;
const double _kFlammeMin = 52;
const double _kFlammeMax = 96;

/// Senkrechter Rand dieser Ansicht. Kleiner als bei den Erklärtexten: Der
/// Kalender hat eine feste Höhe und soll ganz ins Bild.
const double _kRandSenkrechtSerie = 16;

/// Sechs Zeilen, IMMER: Ein Monat belegt vier bis sechs Wochenzeilen
/// (Februar ab Montag: vier; ein 31er ab Samstag: sechs). Fehlende Zeilen
/// bleiben leer stehen, damit die Ansicht beim Blättern nicht springt.
const int _kZeilen = 6;

/// Höhe einer Kalenderzeile und der Luft dazwischen. Die Breite der Zellen
/// ergibt sich aus der Kartenbreite (sieben gleich breite Spalten).
const double _kZeilenHoehe = 26;
const double _kZeilenLuecke = 3;

/// So weit lässt sich höchstens zurückblättern (in Monaten vor dem
/// laufenden) — und nie weiter als bis zum Monat des ersten bekannten
/// Spieltags. Gespeichert werden ohnehin nur die jüngsten 62 Tage; davor
/// wäre jedes Blatt leer.
const int _kMonateZurueck = 2;

/// Wochentage, Montag zuerst.
const _kWochentage = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

/// Monatsnamen für die Kopfzeile des Kalenders.
const _kMonate = [
  'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', //
  'August', 'September', 'Oktober', 'November', 'Dezember',
];

/// Die Serien-Ansicht: Flamme mit Zahl, gegebenenfalls das Ziel, der
/// Kalender. [heute] nur für Tests; sonst gilt die Uhr.
Future<void> zeigeStreakErklaerung(
  BuildContext context, {
  required int streak,
  VoidCallback? onZielSetzen,
  DateTime? heute,
}) async {
  final zielTage = await StreakZielService.ziel();
  final stand = await StreakZielService.stand();
  final spieltage = await FortschrittService.spieltage();
  if (!context.mounted) return;
  // "Erledigt, aber kein Ziel" heisst: zweimal vertagt. Nur dieser Spieler
  // wird nie wieder von selbst gefragt — und bekommt hier den Weg zurück.
  // Solange die Frage noch aussteht, steht hier nichts: Die App fragt von
  // sich aus, ihr vorzugreifen hiesse, dieselbe Frage zweimal zu stellen.
  final zielAbgelehnt = stand == ZielStand.erledigt && zielTage == null;

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(ctx).pop(),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: _kSeitenrand,
          vertical: _kRandSenkrechtSerie,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
          decoration: _kartenStil,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Rollt nur, wenn es trotz kleinerer Flamme nicht reicht. Dann
              // steht die Ansicht UNTEN (reverse): Die Woche mit heute ist
              // das Wichtigste, nicht der Kopf.
              Flexible(
                child: SingleChildScrollView(
                  reverse: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Die Zahl in der Flamme ist Teil der Grafik und wächst
                      // nicht mit der Systemschrift — sonst liefe sie bei
                      // Skala 1,5 aus der Flamme heraus.
                      MediaQuery.withNoTextScaling(
                        child: StreakFlamme(
                          groesse: (MediaQuery.of(ctx).size.height *
                                  _kFlammeAnteil)
                              .clamp(_kFlammeMin, _kFlammeMax),
                          zahl: streak,
                        ),
                      ),
                      Text(
                        t('Deine Serie'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _textDark,
                        ),
                      ),
                      if (zielTage != null) ...[
                        const SizedBox(height: 12),
                        _ZielFortschritt(streak: streak, ziel: zielTage),
                      ],
                      const SizedBox(height: 14),
                      StreakKalender(
                        spieltage: spieltage,
                        heute: heute ?? DateTime.now(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Ein leerer Platzhalter hält "Alles klar" auch ohne
                  // "Ziel setzen" rechts.
                  if (zielAbgelehnt && onZielSetzen != null)
                    Flexible(
                      child: _TextKnopf(
                          text: t('Ziel setzen'), onTap: onZielSetzen),
                    )
                  else
                    const SizedBox.shrink(),
                  Flexible(
                    child: _TextKnopf(
                      text: t('Alles klar'),
                      onTap: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Grüner Textknopf ("Alles klar", "Ziel setzen") mit genug Tippfläche.
class _TextKnopf extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _TextKnopf({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF4A9E4A),
          ),
        ),
      ),
    );
  }
}

/// "Dein Ziel   12 / 14 Tage" und ein schmaler Balken darunter.
class _ZielFortschritt extends StatelessWidget {
  final int streak;
  final int ziel;

  const _ZielFortschritt({required this.streak, required this.ziel});

  @override
  Widget build(BuildContext context) {
    final anteil = ziel <= 0 ? 0.0 : (streak / ziel).clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                t('Dein Ziel'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Der echte Wert, auch über dem Ziel: "20 / 14" liest sich als
            // "darüber". Ein bei 14 angehaltener Zähler sähe aus wie ein
            // Fehler. Bei "100 / 365 Tage" und grosser Schrift wird er
            // verkleinert statt umbrochen.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  t('{a} / {b} Tage', {'a': '$streak', 'b': '$ziel'}),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: streak >= ziel ? _kFlammenTon : _textDark,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(_kZielBalkenHoehe / 2),
          child: LinearProgressIndicator(
            value: anteil,
            minHeight: _kZielBalkenHoehe,
            backgroundColor: _kZielSpur,
            valueColor: const AlwaysStoppedAnimation<Color>(_kFlammenTon),
          ),
        ),
      ],
    );
  }
}

/// Ein Monatsblatt zum Blättern: Kopfzeile "‹ November 2026 ›", darunter
/// Mo–So und alle Tage des Monats.
///
///  * gespielt  → orange gefüllt, weisse Ziffer; Nachbarn in derselben Woche
///                verschmelzen zum Band.
///  * heute     → dunkler Ring (gespielt oder nicht).
///  * leer      → Kartengrau, graue Ziffer.
///  * Zukunft   → nur eine blasse Ziffer.
///
/// Geblättert wird zwischen dem laufenden Monat (vorwärts gesperrt — die
/// Zukunft ist leer) und dem Monat des ersten bekannten Spieltags, höchstens
/// [_kMonateZurueck] zurück. Ohne bekannte Spieltage gibt es nur den
/// laufenden Monat.
class StreakKalender extends StatefulWidget {
  /// Gespielte Tage als "yyyy-MM-dd" (siehe
  /// [FortschrittService.spieltagSchluessel]).
  final Set<String> spieltage;
  final DateTime heute;

  const StreakKalender({
    super.key,
    required this.spieltage,
    required this.heute,
  });

  @override
  State<StreakKalender> createState() => _StreakKalenderState();
}

class _StreakKalenderState extends State<StreakKalender> {
  /// Der gezeigte Monat als Abstand zum laufenden: 0 = dieser Monat,
  /// −1 = der davor, …
  int _versatz = 0;

  /// Wie weit zurückgeblättert werden darf (≤ 0).
  int get _minVersatz {
    if (widget.spieltage.isEmpty) return 0;
    final erster = (widget.spieltage.toList()..sort()).first;
    final d = DateTime.tryParse(erster);
    if (d == null) return 0;
    final h = widget.heute;
    final abstand = (d.year - h.year) * 12 + (d.month - h.month);
    return abstand.clamp(-_kMonateZurueck, 0);
  }

  void _blaettern(int richtung) {
    final neu = _versatz + richtung;
    if (neu > 0 || neu < _minVersatz) return;
    setState(() => _versatz = neu);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.heute;
    final heuteTag = DateTime(h.year, h.month, h.day);
    final monat = DateTime(h.year, h.month + _versatz);
    final tageImMonat = DateTime(monat.year, monat.month + 1, 0).day;
    // Leere Zellen vor dem Ersten: Montag = 0.
    final vorlauf = monat.weekday - 1;

    DateTime? tagIn(int zelle) {
      final n = zelle - vorlauf + 1;
      return (n < 1 || n > tageImMonat)
          ? null
          : DateTime(monat.year, monat.month, n);
    }

    bool gespielt(DateTime? d) =>
        d != null &&
        !d.isAfter(heuteTag) &&
        widget.spieltage.contains(FortschrittService.spieltagSchluessel(d));

    // Tipps im Kalender schliessen die Ansicht nicht — wer knapp neben einen
    // Pfeil tippt, will blättern, nicht gehen. Schliessen bleibt "Alles
    // klar" und der Tipp auf den Rand.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _MonatsPfeil(
                links: true,
                aktiv: _versatz > _minVersatz,
                onTap: () => _blaettern(-1),
              ),
              // Verkleinert statt gekürzt: "November…" verschwiege das Jahr.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${t(_kMonate[monat.month - 1])} ${monat.year}',
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _textDark,
                    ),
                  ),
                ),
              ),
              _MonatsPfeil(
                links: false,
                aktiv: _versatz < 0,
                onTap: () => _blaettern(1),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final w in _kWochentage)
                Expanded(
                  child: Text(
                    t(w),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _kGrau,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var zeile = 0; zeile < _kZeilen; zeile++) ...[
            if (zeile > 0) const SizedBox(height: _kZeilenLuecke),
            _KalenderZeile(
              tage: [for (var s = 0; s < 7; s++) tagIn(zeile * 7 + s)],
              gespielt: [
                for (var s = 0; s < 7; s++) gespielt(tagIn(zeile * 7 + s)),
              ],
              heute: heuteTag,
            ),
          ],
        ],
      ),
    );
  }
}

/// Pfeil zum Blättern — gemalt statt als Icon oder Schriftzeichen, damit er
/// überall gleich aussieht. Gesperrt: blass und ohne Wirkung.
class _MonatsPfeil extends StatelessWidget {
  final bool links;
  final bool aktiv;
  final VoidCallback onTap;

  const _MonatsPfeil({
    required this.links,
    required this.aktiv,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: aktiv,
      label: links ? t('Vorheriger Monat') : t('Nächster Monat'),
      child: GestureDetector(
        key: ValueKey(links ? 'monat_zurueck' : 'monat_vor'),
        behavior: HitTestBehavior.opaque,
        onTap: aktiv ? onTap : () {},
        child: SizedBox(
          width: 40,
          height: 32,
          child: CustomPaint(
            painter: _PfeilMaler(
              links: links,
              farbe: aktiv ? _textDark : _kGrau.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}

class _PfeilMaler extends CustomPainter {
  final bool links;
  final Color farbe;

  _PfeilMaler({required this.links, required this.farbe});

  @override
  void paint(Canvas canvas, Size size) {
    final m = size.center(Offset.zero);
    const breite = 4.5; // halbe Breite des Winkels
    const hoehe = 7.0; // halbe Höhe
    final spitze = links ? m.dx - breite : m.dx + breite;
    final ruecken = links ? m.dx + breite : m.dx - breite;
    final pfad = Path()
      ..moveTo(ruecken, m.dy - hoehe)
      ..lineTo(spitze, m.dy)
      ..lineTo(ruecken, m.dy + hoehe);
    canvas.drawPath(
      pfad,
      Paint()
        ..color = farbe
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PfeilMaler alt) =>
      alt.links != links || alt.farbe != farbe;
}

/// Eine Woche: hinten die Flächen (gemalt), vorn die Ziffern. Zellen ohne
/// Tag (vor dem Ersten, nach dem Letzten, leere Zeilen) bleiben ganz leer.
///
/// Die Flächen werden als GANZES gemalt, nicht Zelle für Zelle: Sieben
/// Spalten teilen eine Breite, die selten glatt durch sieben geht, und
/// aneinanderstossende Zellen zeigten an jeder Fuge eine feine helle Naht.
/// Ein Band ist hier eine einzige Form, von seinem ersten bis zum letzten
/// Tag. Es reisst am Zeilenende — jede Woche steht für sich.
class _KalenderZeile extends StatelessWidget {
  final List<DateTime?> tage;
  final List<bool> gespielt;
  final DateTime heute;

  const _KalenderZeile({
    required this.tage,
    required this.gespielt,
    required this.heute,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kZeilenHoehe,
      child: CustomPaint(
        painter: _ZeilenFlaechen(
          gespielt: gespielt,
          leer: [for (final d in tage) d == null || d.isAfter(heute)],
          heuteIndex: tage.indexOf(heute),
        ),
        child: Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: tage[i] == null
                    ? const SizedBox.shrink()
                    : Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${tage[i]!.day}',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: gespielt[i] || tage[i] == heute
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: tage[i]!.isAfter(heute)
                                  ? _kGrau.withValues(alpha: 0.45)
                                  : gespielt[i]
                                      ? Colors.white
                                      : (tage[i] == heute
                                          ? _textDark
                                          : _kGrau),
                            ),
                          ),
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ZeilenFlaechen extends CustomPainter {
  final List<bool> gespielt;

  /// Keine Fläche: kein Tag dieses Monats, oder ein Tag in der Zukunft.
  final List<bool> leer;

  /// −1, wenn heute nicht in dieser Zeile liegt.
  final int heuteIndex;

  _ZeilenFlaechen({
    required this.gespielt,
    required this.leer,
    required this.heuteIndex,
  });

  /// Abstand einer Fläche zum Zellrand — zwischen zwei Tagen also die
  /// doppelte Lücke.
  static const double _einzug = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final zelle = size.width / 7;
    final rund = Radius.circular(size.height / 2);
    RRect form(int von, int bis, [double extra = 0]) => RRect.fromLTRBR(
          von * zelle + _einzug + extra,
          extra,
          (bis + 1) * zelle - _einzug - extra,
          size.height - extra,
          rund,
        );

    final grau = Paint()..color = _kLeerFlaeche;
    final band = Paint()..color = _kGespieltFlaeche;

    var i = 0;
    while (i < 7) {
      if (leer[i]) {
        i++;
      } else if (gespielt[i]) {
        var ende = i;
        while (ende < 6 && gespielt[ende + 1]) {
          ende++;
        }
        canvas.drawRRect(form(i, ende), band);
        i = ende + 1;
      } else {
        canvas.drawRRect(form(i, i), grau);
        i++;
      }
    }

    // Heute: ein Ring obenauf, als eigene runde Form — auch mitten im Band.
    if (heuteIndex >= 0) {
      canvas.drawRRect(
        form(heuteIndex, heuteIndex, 1),
        Paint()
          ..color = _textDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_ZeilenFlaechen alt) =>
      !listEquals(alt.gespielt, gespielt) ||
      !listEquals(alt.leer, leer) ||
      alt.heuteIndex != heuteIndex;
}

