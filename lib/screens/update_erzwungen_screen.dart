import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../l10n/uebersetzungen.dart';
import '../services/knopf_rueckmeldung.dart';
import '../services/update_zwang_service.dart';
import '../theme/app_theme.dart';
import '../theme/systemrand.dart';
import '../widgets/gradnetz.dart';

// ── Maße ─────────────────────────────────────────────────────────────────────
//
// Leitgröße ist das Symbol: Überschrift, Text und Abstände leiten sich als
// Verhältnis davon ab. Wer die Figur größer haben will, ändert eine Zahl.
// Ausgenommen bleibt der Seitenrand — der gehört zum Bildschirm, nicht zur
// Figur, und darf absolut sein (siehe Design-System).
const double _kSeitenrand = 32;

/// Anteil der Bildschirmhöhe, gedeckelt für Handy und Tablet.
double _symbolGroesse(Size schirm) =>
    (schirm.height * 0.13).clamp(84.0, 132.0);

const _kTitelAnteil = 0.21; // × Symbolgröße
const _kTextAnteil = 0.125;
const _kAbstandSymbolTitel = 0.22;
const _kAbstandTitelText = 0.14;

const _cDunkel = Color(0xFF1A1A1A);

/// Vollbild-Sperre: Diese Fassung ist zu alt, es geht erst nach dem Update
/// weiter.
///
/// ══ KEIN WEG DARAN VORBEI ══════════════════════════════════════════════════
///
/// Der Screen ist das `home` der App und liegt nicht als Route darüber — es
/// gibt also nichts, wohin ein Zurück führen könnte. Das PopScope fängt
/// zusätzlich die Zurück-Gesten von Android ab, damit die App nicht einfach
/// geschlossen und mit demselben Zustand wieder geöffnet werden kann (dann
/// käme sie hier wieder heraus, aber der Umweg soll gar nicht erst wirken).
///
/// Geprüft wird VOR allem anderen — vor Anmeldung, Namenswahl und Willkommen
/// (siehe StartWrapper). Eine Sperre, die erst nach dem Login greift, wäre
/// für den Teil der Nutzer wirkungslos, der gar nicht angemeldet ist.
///
/// ══ WARUM KEIN "SPÄTER" ════════════════════════════════════════════════════
///
/// Weil die Sperre nur greift, wenn die Schwelle bewusst angehoben wurde —
/// also in genau den Fällen, in denen die alte Fassung nicht mehr laufen
/// SOLL. Ein Wegklicken wäre dann eine Einladung, mit einer Fassung
/// weiterzuspielen, von der man weiss, dass sie kaputt ist. Der Schutz gegen
/// ein versehentliches Aussperren liegt an anderer Stelle: Jeder Fehlerfall
/// der Prüfung lässt rein (siehe [UpdateZwangService]).
class UpdateErzwungenScreen extends StatelessWidget {
  /// DEBUG: Vorschau aus dem Debug-Bereich — mit Zurück-Geste verlassbar.
  /// Wirkt nur in kDebugMode; die echte Sperre bleibt eine Sackgasse.
  final bool debugVorschau;

  const UpdateErzwungenScreen({super.key, this.debugVorschau = false});

  @override
  Widget build(BuildContext context) {
    final schirm = MediaQuery.of(context).size;
    final symbol = _symbolGroesse(schirm);

    return PopScope(
      canPop: kDebugMode && debugVorschau,
      child: Scaffold(
        backgroundColor: kHintergrund,
        body: GradnetzHintergrund(
          schritt: 0,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                _kSeitenrand,
                _kSeitenrand,
                _kSeitenrand,
                untererRand(context, _kSeitenrand),
              ),
              child: Column(
                children: [
                  // DER INHALT SCROLLT, DER KNOPF BLEIBT.
                  //
                  // Dieser Screen ist eine Sackgasse: Läuft hier etwas über,
                  // kommt der Spieler nicht an den Knopf und damit nirgendwo
                  // hin. Auf einem 320x568-Gerät mit Schriftskala 1,5 lief
                  // die Spalte um 187 Pixel über — gemessen, nicht geschätzt
                  // (test/update_zwang_test.dart prüft alle vier Kombinationen
                  // weiter).
                  //
                  // Das Muster wie im Lernpfad-Quiz: Der Scrollbereich bekommt
                  // mindestens seine eigene Höhe als minHeight, dadurch
                  // zentriert die innere Spalte, solange der Platz reicht, und
                  // scrollt erst, wenn nicht. Keine erzwungene Zentrierung,
                  // kein Überlauf.
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, grenzen) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: grenzen.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('🚀', style: TextStyle(fontSize: symbol)),
                              SizedBox(height: symbol * _kAbstandSymbolTitel),
                              Text(
                                t('Bitte aktualisiere GeoMania'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: symbol * _kTitelAnteil,
                                  fontWeight: FontWeight.w800,
                                  color: _cDunkel,
                                  height: 1.2,
                                ),
                              ),
                              SizedBox(height: symbol * _kAbstandTitelText),
                              Text(
                                t('Diese Version wird nicht mehr unterstützt. '
                                    'Lade die neue Fassung, dann geht es '
                                    'weiter — dein Fortschritt bleibt '
                                    'erhalten.'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: symbol * _kTextAnteil,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textMid,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: symbol * _kAbstandTitelText),
                  const _StoreKnopf(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Der 3D-Knopf der App (Farbe, Radius, Rand, Schattenversatz wie
/// [ChallengeFertigButton] — bewusst dieselben Kennwerte).
///
/// Mit eigenem Zustand, weil der Store-Aufruf scheitern kann: ohne
/// Rückmeldung wäre ein Tipp, der nichts tut, von einem Tipp, der nicht
/// ankam, nicht zu unterscheiden — und der Spieler sitzt hier fest.
class _StoreKnopf extends StatefulWidget {
  const _StoreKnopf();

  @override
  State<_StoreKnopf> createState() => _StoreKnopfState();
}

class _StoreKnopfState extends State<_StoreKnopf> {
  bool _laeuft = false;
  bool _fehler = false;

  Future<void> _tippen() async {
    if (_laeuft) return;
    knopfRueckmeldung();
    setState(() {
      _laeuft = true;
      _fehler = false;
    });
    final geklappt = await UpdateZwangService.storeOeffnen();
    if (!mounted) return;
    setState(() {
      _laeuft = false;
      _fehler = !geklappt;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: _tippen,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: _cDunkel, width: 2.5),
              boxShadow: const [
                BoxShadow(
                    color: _cDunkel, offset: Offset(0, 4), blurRadius: 0),
              ],
            ),
            child: Text(
              t('Jetzt aktualisieren'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        if (_fehler) ...[
          const SizedBox(height: 14),
          Text(
            t('Der Store lässt sich nicht öffnen. Suche GeoMania bitte von '
                'Hand im Store deines Geräts.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFFD94040),
            ),
          ),
        ],
      ],
    );
  }
}
