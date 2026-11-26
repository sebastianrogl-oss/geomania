import 'package:flutter/foundation.dart' show kDebugMode;

import '../data/country_rankings.dart';
import 'challenge_ergebnis_service.dart';
import 'challenge_rekord_service.dart';
import 'daily_challenge.dart';
import 'daily_resume_service.dart';

/// Testhilfen für den Debug-Bereich der Einstellungen — NIE IM RELEASE.
///
/// Jeder Zugriff von außen geht über einen Getter, der im Release-Build
/// fest `null` bzw. `false` liefert. `kDebugMode` ist eine Compile-Zeit-
/// Konstante: Im Release fällt der Zweig samt gesetztem Wert heraus, und
/// selbst ein versehentlich gesetzter Wert hätte keine Wirkung.
///
/// Der Zustand liegt NUR IM SPEICHER, nicht in SharedPreferences. Nach einem
/// Neustart der App ist er weg — eine vergessene Einstellung kann so nicht
/// tagelang still die Tages-Challenges verbiegen.
class DebugTestHilfen {
  DebugTestHilfen._();

  static String? _kategorieId;

  /// Die Kategorie, die Higher/Lower, großes Schätzen und Ranking statt der
  /// Tageskategorie spielen sollen — oder null für den normalen Tageszug.
  static RankingCategory? get erzwungeneKategorie {
    if (!kDebugMode) return null;
    final id = _kategorieId;
    if (id == null) return null;
    for (final k in rankingCategories) {
      if (k.id == id) return k;
    }
    return null;
  }

  /// Setzt die erzwungene Kategorie (null hebt sie auf) und macht die drei
  /// betroffenen Challenges für heute wieder spielbar.
  ///
  /// Zurückgesetzt wird mit, weil sonst zwei Dinge das Erzwingen ins Leere
  /// laufen ließen: Eine heute schon gespielte Challenge zeigt nur noch ihr
  /// Ergebnis, und ein liegengebliebener Zwischenstand würde mit den Ländern
  /// der ALTEN Kategorie fortgesetzt — Länder, für die die neue vielleicht
  /// gar keinen Wert hat.
  static Future<void> kategorieErzwingen(String? id) async {
    if (!kDebugMode) return;
    _kategorieId = id;
    for (final c in _kategorieChallenges) {
      await challengeZuruecksetzen(c);
    }
  }

  /// Darf ein Ergebnis gerade in die Tages-Rangliste?
  ///
  /// Nicht, solange eine Kategorie erzwungen ist: Die Rangliste vergleicht
  /// alle Spieler eines Tages in DERSELBEN Kategorie. Ein Ergebnis aus einer
  /// anderen stünde dort zwischen echten Spielern und wäre nicht vergleichbar.
  static bool get ranglisteGesperrt =>
      kDebugMode && erzwungeneKategorie != null;

  /// Die Challenges, die eine Kategorie aus [rankingCategories] ziehen. IDs
  /// wie in den Screens ([TagesSeedService.seedFuer]), nicht wie in der
  /// Rangliste.
  static const _kategorieChallenges = ['preis', 'higher_lower', 'ranking_game'];

  /// Macht EINE Tages-Challenge für heute wieder spielbar — dasselbe wie der
  /// Gesamt-Reset im Debug-Bereich, nur für eine.
  ///
  /// Die Erledigt-Marke liegt als Liste aller heute erledigten Challenges in
  /// einem Schlüssel; sie wird deshalb gezielt um diese eine ID gekürzt statt
  /// ganz gelöscht.
  static Future<void> challengeZuruecksetzen(String id) async {
    if (!kDebugMode) return;
    await DailyChallenge.debugHeuteEntfernen(id);
    await ChallengeRekordService.debugHeutigePunkteLoeschen(id);
    await ChallengeErgebnisService.debugLoeschen(id);
    await DailyResumeService.debugLoeschen(id);
  }
}
