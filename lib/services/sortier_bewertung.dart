/// Bewertung einer Sortier-Reihenfolge, die GLEICHSTÄNDE als gleichwertig
/// behandelt.
///
/// ══ DAS PROBLEM ═══════════════════════════════════════════════════════════
///
/// Beide Sortier-Spiele hatten EINE gespeicherte Musterlösung und verglichen
/// Platz für Platz, welches Land dort steht. Haben zwei Länder denselben Wert,
/// ist die Reihenfolge zwischen ihnen aber nicht bestimmt — welches von beiden
/// in der Musterlösung zufällig vorn landete, entschied der Sortieralgorithmus.
/// Der Spieler konnte es nicht wissen und lag in der Hälfte der Fälle "falsch",
/// obwohl seine Reihenfolge genauso richtig war.
///
/// Das ist kein Randfall: Beim BIP-Wachstum teilen sich Frankreich und Italien
/// 0,9 %, Großbritannien und die Niederlande 0,1 %. Bei grob gerundeten
/// Datensätzen (Internetgeschwindigkeit, Korruption) stehen Dutzende Länder
/// auf demselben Wert, und bei Olympia-Medaillen oder Küstenlängen ist die
/// gemeinsame 0 besonders ärgerlich: ein Binnenstaat kommt nicht "vor" einem
/// anderen Binnenstaat.
///
/// ══ DIE LÖSUNG ════════════════════════════════════════════════════════════
///
/// Bewertet wird nicht mehr, WELCHES Land an einer Stelle steht, sondern
/// welcher WERT dort steht. Daraus folgt beides von selbst:
///
///   - Eine Reihenfolge ist richtig, wenn die Werte monoton fallen (bzw.
///     steigen) — [istRichtig]. Zwei gleiche Werte nebeneinander sind in
///     jeder Anordnung monoton, also sind alle Anordnungen richtig.
///   - Verglichen wird nicht gegen eine beliebige, sondern gegen die
///     AUSGERICHTETE Musterlösung [musterloesung]: dieselbe Sortierung, die
///     innerhalb von Gleichstands-Gruppen aber die Reihenfolge des Spielers
///     übernimmt. Ein Zug, der nur innerhalb solcher Gruppen abweicht, ist
///     damit Platz für Platz deckungsgleich — [richtigeStellen] gibt die
///     volle Zahl.
///
/// Die ausgerichtete Musterlösung ist auch die, die in der Auflösung
/// ANGEZEIGT wird. Vorher stand über einer Reihenfolge, die genauso richtig
/// war wie die des Spielers, "so wäre es richtig gewesen". Und weil Anzeige
/// und Bewertung dieselbe Liste benutzen, kann die Teilpunktzahl nicht mehr
/// von den grün markierten Zeilen abweichen — ein Fehler, der beim Bauen
/// dieser Klasse genau einmal drin war.
///
/// Die beiden Zusagen hängen zusammen: [istRichtig] ist genau dann wahr,
/// wenn [richtigeStellen] alle Stellen zählt. Ein monotoner Zug ist bereits
/// sortiert, und eine stabile Sortierung lässt ihn unverändert.
///
/// ══ NULL ══════════════════════════════════════════════════════════════════
///
/// Beide Spiele filtern vorher auf Länder mit echten Daten, null sollte hier
/// also nie ankommen. Kommt es trotzdem an, zählt es als "unbekannt" und
/// landet am Ende der Reihenfolge, statt eine Ausnahme zu werfen — mitten im
/// Spiel ist eine leicht merkwürdige Reihenfolge besser als ein Absturz.
class SortierBewertung {
  const SortierBewertung._();

  /// Sortierwert eines Elements. Null wird so eingeordnet, dass es immer am
  /// Ende landet, egal in welche Richtung sortiert wird.
  static double _wert<T>(
          T x, double? Function(T) wert, bool groessteZuerst) =>
      wert(x) ??
      (groessteZuerst ? double.negativeInfinity : double.infinity);

  /// Ist [spielerzug] eine korrekte Reihenfolge?
  ///
  /// Geprüft wird die Monotonie der Werte, nicht die Übereinstimmung mit
  /// einer Musterlösung — deshalb sind bei Gleichstand alle Anordnungen der
  /// gleichwertigen Elemente richtig.
  static bool istRichtig<T>(
    List<T> spielerzug,
    double? Function(T) wert, {
    bool groessteZuerst = true,
  }) {
    for (var i = 1; i < spielerzug.length; i++) {
      final vorher = _wert(spielerzug[i - 1], wert, groessteZuerst);
      final jetzt = _wert(spielerzug[i], wert, groessteZuerst);
      if (groessteZuerst ? jetzt > vorher : jetzt < vorher) return false;
    }
    return true;
  }

  /// Zahl der Stellen, an denen der Zug mit der ausgerichteten Musterlösung
  /// übereinstimmt — die Teilpunktzahl einer Runde.
  ///
  /// Weicht der Zug nur innerhalb von Gleichstands-Gruppen ab, sind das alle
  /// Stellen. Genau dieselbe Zahl ergibt der Platz-für-Platz-Vergleich, den
  /// die Auflösung für die grünen und roten Zeilen rechnet; Punktzahl und
  /// Farben können deshalb nicht auseinanderlaufen.
  static int richtigeStellen<T>(
    List<T> spielerzug,
    double? Function(T) wert, {
    bool groessteZuerst = true,
  }) {
    // Über die Ausgangsindizes statt über die Elemente: eine Liste kann
    // dasselbe Element zweimal enthalten, und dann wäre ein Vergleich per
    // indexOf nicht eindeutig. _sortierIndizes liefert, von welcher Stelle
    // des Zuges das Element an Stelle i der Musterlösung kommt — stimmt das
    // mit i überein, sitzt es richtig.
    final idx = _sortierIndizes(spielerzug, wert, groessteZuerst);
    var treffer = 0;
    for (var i = 0; i < idx.length; i++) {
      if (idx[i] == i) treffer++;
    }
    return treffer;
  }

  /// Eine korrekte Reihenfolge von [spielerzug], die bei Gleichstand die
  /// Reihenfolge des Spielers beibehält.
  ///
  /// Also eine STABILE Sortierung. Dart's [List.sort] ist das nicht
  /// zugesichert — bei kurzen Listen zwar faktisch stabil (Insertion Sort),
  /// aber das ist eine Eigenschaft der aktuellen Implementierung und keine
  /// Zusage. Die Stabilität ist hier der ganze Punkt, deshalb wird sie über
  /// den Ausgangsindex erzwungen und nicht der Laufzeit überlassen.
  static List<T> musterloesung<T>(
    List<T> spielerzug,
    double? Function(T) wert, {
    bool groessteZuerst = true,
  }) {
    final idx = _sortierIndizes(spielerzug, wert, groessteZuerst);
    return [for (final i in idx) spielerzug[i]];
  }

  /// Die Stellen des Zuges in der Reihenfolge der Musterlösung: idx[i] sagt,
  /// von welcher Stelle des Zuges das Element an Stelle i der Lösung kommt.
  ///
  /// Der gemeinsame Kern von [musterloesung] und [richtigeStellen] — damit
  /// Anzeige und Bewertung nicht zwei Sortierungen rechnen, die
  /// auseinanderlaufen können.
  static List<int> _sortierIndizes<T>(
      List<T> spielerzug, double? Function(T) wert, bool groessteZuerst) {
    final idx = List.generate(spielerzug.length, (i) => i, growable: false);
    idx.sort((a, b) {
      final va = _wert(spielerzug[a], wert, groessteZuerst);
      final vb = _wert(spielerzug[b], wert, groessteZuerst);
      final c = groessteZuerst ? vb.compareTo(va) : va.compareTo(vb);
      return c != 0 ? c : a.compareTo(b);
    });
    return idx;
  }
}
