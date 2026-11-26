import 'package:flutter/material.dart';
import '../l10n/uebersetzungen.dart';
import '../services/challenge_panel_signal.dart';
import '../services/knopf_rueckmeldung.dart';
import 'app_knopf.dart';
import 'streak_feier_overlay.dart';

/// Einheitlicher Abschluss-Button für alle Tages-Challenge-Ergebnis-Screens
/// — Stil und Text ("Fertig") stammen vom früheren Portfolio-Auflösungs-Screen,
/// ersetzt die vorher je Challenge unterschiedlichen "Weiter"-Buttons.
///
/// Der Knopfklang sitzt bewusst HIER und nicht in den vier Challenges: der
/// Button ist ohnehin schon der gemeinsame Baustein für ihren Abschluss, und
/// so kann keine Challenge ihn beim nächsten Umbau vergessen.
///
/// ── Und aus demselben Grund die Streak-Feier ──────────────────────────────
///
/// Seit die Tages-Challenges den Streak mitzählen, gehört ihnen auch die
/// Feier. Sie hier einzuhängen ist die einzige Stelle, die alle vier ohne
/// Kopie erreicht: [DailyChallenge.markDone] zählt den Tag (hat aber keinen
/// BuildContext), dieser Knopf zeigt den Moment.
///
/// BEIM VERLASSEN und nicht beim Erscheinen der Ergebnis-Ansicht: Ein
/// Vollbild-Moment, der über dem gerade erspielten Ergebnis aufgeht, nimmt
/// ihm das Gewicht. Erst das Ergebnis, dann die Feier, dann zurück zum Panel.
class ChallengeFertigButton extends StatelessWidget {
  final VoidCallback? onTap;

  const ChallengeFertigButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        knopfRueckmeldung();
        // Blockiert, bis der Nutzer die Feier weggetippt hat — steht heute
        // keine aus, kehrt der Aufruf sofort zurück.
        await streakFeierNachChallenge(context);
        if (!context.mounted) return;
        if (onTap != null) {
          onTap!();
        } else {
          ChallengePanelSignal.zurueckZumPanel(context);
        }
      },
      // Die Optik liegt in [AppKnopf]; getippt wird hier aussen, der
      // innere Knopf nimmt keine Berührung an — sonst liefe ein Tipp doppelt.
      child: AbsorbPointer(child: AppKnopf(text: t('Fertig'), onTap: null)),
    );
  }
}
