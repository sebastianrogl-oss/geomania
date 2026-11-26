import 'package:shared_preferences/shared_preferences.dart';

import 'spielstand.dart';

/// Räumt Überreste entfernter Spiele aus den SharedPreferences.
///
/// Heute nur das Portfolio: Seit Size It Up seinen Platz eingenommen hat,
/// liest niemand mehr 'pf_kapital', 'pf_verlauf', 'pf_stil_…' und Co. Sie
/// lägen sonst für immer auf dem Gerät.
///
/// Läuft bei jedem Start und ist billig: Ein Blick über die Schlüssel, und
/// nach dem ersten Lauf findet er nichts mehr. Ein Merker "schon erledigt"
/// wäre falsch — ein alter Cloud-Stand könnte die Schlüssel zurückbringen.
/// Das verhindert zwar schon die Zusammenführung ([kVerworfenePraefixe]),
/// aber doppelt hält hier besser als ein Zustand mehr.
class SpielstandAltlasten {
  SpielstandAltlasten._();

  static Future<void> aufraeumen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final weg = prefs
          .getKeys()
          .where((k) => kVerworfenePraefixe.any(k.startsWith))
          .toList();
      for (final k in weg) {
        await prefs.remove(k);
      }
    } catch (_) {
      // Aufräumen ist Kür. Ein Fehler hier darf den Start nie aufhalten.
    }
  }
}
