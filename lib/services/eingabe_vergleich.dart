/// Der Vergleich von Nutzer-Eingabe und richtiger Antwort in den
/// Eingabe-Modi (Hauptstadt eintippen, Ländername zu Flagge, Ländername zu
/// Umriss).
///
/// ══ DAS PROBLEM ════════════════════════════════════════════════════════════
///
/// Die Antworten stehen im Datensatz in korrekter Schreibweise, und das
/// bleibt auch so: "Reykjavík", "Chișinău", "Bogotá", "Brüssel". Genau diese
/// Form wird als Lösung angezeigt — ein Quiz, das falsch schreibt, bringt
/// nichts bei.
///
/// Nur: Diese Zeichen hat ein Spieler nicht auf der Tastatur, und oft weiß er
/// gar nicht, dass sie dort hingehören. "Chisinau" ist inhaltlich richtig.
///
/// ══ ZWEI FORMEN, NICHT EINE ════════════════════════════════════════════════
///
/// Der entscheidende Punkt, und der Grund, warum eine einzige "kanonische
/// Form" hier nicht reicht: Für deutsche Umlaute gibt es ZWEI gleichermaßen
/// richtige Tippweisen, und sie führen zu verschiedenen Buchstaben.
///
///     Brüssel  ->  "Brussel"   (Grundbuchstabe)
///     Brüssel  ->  "Bruessel"  (deutsche Umschrift)
///
/// Die Vorgängerfassung bildete `ü` fest auf `ue` ab. "Bruessel" ging damit,
/// "Brussel" wurde abgelehnt — bei sieben Hauptstädten und Ländernamen des
/// Datensatzes. Wer stattdessen fest auf `u` abbildet, dreht den Fehler nur
/// um.
///
/// Deshalb erzeugt [eingabeFormen] ZWEI Fassungen jeder Zeichenkette, und
/// [eingabeStimmt] akzeptiert, wenn sich die Mengen von Eingabe und Antwort
/// überschneiden. Zwei Fassungen und nicht eine Variante je Zeichen: Die
/// Umschrift wird auf die GANZE Zeichenkette angewandt oder gar nicht. Ein
/// Spieler, der "ue" tippt, tippt auch "oe" — niemand mischt die Systeme
/// innerhalb eines Wortes, und pro Zeichen zu variieren wären bei drei
/// Umlauten schon acht Fassungen.
///
/// ══ WIE DIE DIAKRITIKA FALLEN ══════════════════════════════════════════════
///
/// Gewünscht war Unicode-NFD plus Entfernen der kombinierenden Zeichen.
/// Dart's Kern kann das nicht — es gibt keinen Normalisierer in `dart:core`,
/// und ein Paket dafür wäre eine Abhängigkeit für eine Tabelle. Hier steht
/// deshalb beides, was NFD leisten würde, und zwar getrennt:
///
///  1. KOMBINIERENDE ZEICHEN (U+0300–U+036F) werden verworfen. Das ist der
///     zweite Schritt von NFD wörtlich — und er ist nicht theoretisch:
///     macOS und iOS liefern Text oft in zerlegter Form, "í" kommt dort als
///     "i" + U+0301 an. Diese Eingaben sind damit von Haus aus abgedeckt.
///  2. ZUSAMMENGESETZTE ZEICHEN führt [_grundbuchstabe] auf ihren
///     Grundbuchstaben zurück — das Ergebnis, das NFD für den ersten Schritt
///     liefern würde, als Tabelle. Abgedeckt sind Latin-1 Supplement und
///     Latin Extended-A vollständig, dazu die rumänischen Komma-Buchstaben
///     und die Fälle, die NFD gar nicht zerlegt (ß, æ, œ, ø, ł, đ, ð, þ, ı).
///
/// Was weder zerlegt noch in der Tabelle steht, BLEIBT STEHEN statt still
/// verschluckt zu werden. Das ist Absicht: Ein verschlucktes Zeichen würde
/// aus "Chișinău" ein "chiinu" machen, und niemand käme je darauf, warum die
/// richtige Antwort nicht zählt. So bleibt die Lücke sichtbar — und
/// [ungedeckteZeichen] macht sie prüfbar. test/eingabe_sonderzeichen_test.dart
/// geht damit JEDE Antwort jedes Datensatzes durch und schlägt an, wenn ein
/// Zeichen durchfällt. Latin Extended Additional (vietnamesische
/// Vorkomposita) ist bewusst nicht eingetragen — im Datensatz kommt davon
/// nichts vor, und käme es dazu, sagt es der Test.
///
/// ══ TRENNZEICHEN UND LEERZEICHEN FALLEN GANZ WEG ═══════════════════════════
///
/// Dieselbe Fehlerklasse, nur ohne Diakritika: "Washington D.C." gegen
/// "Washington DC", "St. Lucia" gegen "St Lucia", "Mexiko-Stadt" gegen
/// "Mexiko Stadt", "Nukuʻalofa" gegen "Nuku'alofa". Punkte, Bindestriche,
/// Apostrophe (auch das Okina U+02BB, das im Datensatz vorkommt) und
/// Leerzeichen zu entfernen räumt alle vier auf einmal weg.
///
/// Gefahrlos ist das nicht automatisch — es macht den Vergleich großzügiger,
/// und zwei verschiedene Antworten könnten zusammenfallen. Nachgemessen über
/// alle fünf Datensätze (Ländernamen und Hauptstädte je deutsch und
/// englisch, alle_laender) plus die Aliase gegen fremde Länder: KEINE EINZIGE
/// Kollision. Ein Test hält das fest, damit ein neues Land es nicht
/// unbemerkt kippt.
library;

/// Zeichen, die für den Vergleich verschwinden: Leerraum, Bindestriche,
/// Apostrophe in allen Schreibweisen (einschließlich des Okina U+02BB aus
/// "Nukuʻalofa"), Punkte, Kommas, Klammern, Schrägstriche.
final RegExp _trenner = RegExp(r"[\s\-‐-―'’‘`´ʻʼ.,()/]");

/// Kombinierende diakritische Zeichen — der Rest, den NFD hinterlässt.
final RegExp _kombinierend = RegExp(r'[̀-ͯ]');

/// Grundbuchstabe je zusammengesetztem Zeichen (nur Kleinschreibung; der
/// Vergleich schaltet vorher auf klein).
///
/// Vollständig für Latin-1 Supplement und Latin Extended-A, plus die
/// rumänischen Komma-Buchstaben (ș/ț, die im Datensatz vorkommen) und die
/// Zeichen, die NFD nicht zerlegt, weil sie keine Diakritika tragen, sondern
/// eigene Buchstaben sind (ß, æ, œ, ø, ł, đ, ð, þ, ħ, ı, ŋ, ĸ, ŧ).
const Map<String, String> _grundbuchstabe = {
  // ── Latin-1 Supplement ──────────────────────────────────────────────────
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'æ': 'ae',
  'ç': 'c',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ð': 'd', 'ñ': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
  'ý': 'y', 'þ': 'th', 'ÿ': 'y',
  'ß': 'ss',
  // ── Latin Extended-A ────────────────────────────────────────────────────
  'ā': 'a', 'ă': 'a', 'ą': 'a',
  'ć': 'c', 'ĉ': 'c', 'ċ': 'c', 'č': 'c',
  'ď': 'd', 'đ': 'd',
  'ē': 'e', 'ĕ': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e',
  'ĝ': 'g', 'ğ': 'g', 'ġ': 'g', 'ģ': 'g',
  'ĥ': 'h', 'ħ': 'h',
  'ĩ': 'i', 'ī': 'i', 'ĭ': 'i', 'į': 'i', 'ı': 'i', 'ĳ': 'ij',
  'ĵ': 'j', 'ķ': 'k', 'ĸ': 'k',
  'ĺ': 'l', 'ļ': 'l', 'ľ': 'l', 'ŀ': 'l', 'ł': 'l',
  'ń': 'n', 'ņ': 'n', 'ň': 'n', 'ŉ': 'n', 'ŋ': 'n',
  'ō': 'o', 'ŏ': 'o', 'ő': 'o', 'œ': 'oe',
  'ŕ': 'r', 'ŗ': 'r', 'ř': 'r',
  'ś': 's', 'ŝ': 's', 'ş': 's', 'š': 's', 'ſ': 's',
  'ţ': 't', 'ť': 't', 'ŧ': 't',
  'ũ': 'u', 'ū': 'u', 'ŭ': 'u', 'ů': 'u', 'ű': 'u', 'ų': 'u',
  'ŵ': 'w', 'ŷ': 'y',
  'ź': 'z', 'ż': 'z', 'ž': 'z',
  // ── Rumänisch (Komma unten, nicht Cedille) ──────────────────────────────
  'ș': 's', 'ț': 't',
};

/// Die deutsche/nordische Umschrift — die zweite Lesart.
///
/// Gilt nur für die Zeichen, bei denen zwei Tippweisen üblich sind. Alle
/// übrigen Diakritika fallen auch in dieser Fassung auf ihren Grundbuchstaben:
/// Wer "Bruessel" tippt, tippt bei "Brasília" trotzdem "Brasilia".
const Map<String, String> _umschrift = {
  'ä': 'ae', 'ö': 'oe', 'ü': 'ue',
  'å': 'aa', 'ø': 'oe', 'æ': 'ae', 'œ': 'oe',
  // ß ist in beiden Fassungen 'ss' und steht nur der Vollständigkeit halber
  // hier — ohne diesen Eintrag käme es aus _grundbuchstabe mit demselben
  // Ergebnis.
  'ß': 'ss',
};

String _bau(String s, Map<String, String> vorrang) {
  final roh = s.toLowerCase().replaceAll(_kombinierend, '');
  final b = StringBuffer();
  // Zeichenweise über die Codepoints: runes statt split(''), damit ein
  // Zeichen außerhalb der BMP nicht in zwei Hälften zerfällt. Im Datensatz
  // kommt keines vor — aber eine Eingabe ist alles, was jemand eintippt, und
  // ein zerlegtes Emoji wäre ein Absturz an einer Stelle, an der niemand ihn
  // sucht.
  for (final r in roh.runes) {
    final c = String.fromCharCode(r);
    final ersatz = vorrang[c] ?? _grundbuchstabe[c];
    if (ersatz != null) {
      b.write(ersatz);
      continue;
    }
    if (_trenner.hasMatch(c)) continue;
    b.write(c);
  }
  return b.toString();
}

/// Die kanonische Form einer Eingabe: klein, ohne Diakritika, ohne Trenn- und
/// Leerzeichen.
///
/// Für den Vergleich ist [eingabeFormen] zuständig — diese Funktion ist die
/// erste der beiden Fassungen und zugleich die, die sich zum Nachsehen und
/// für Fehlermeldungen anbietet.
String normalisiereEingabe(String s) => _bau(s, const {});

/// Alle Fassungen, in denen ein Spieler [s] vernünftigerweise eintippen
/// könnte — in der Regel eine, bei deutschen Umlauten zwei.
Set<String> eingabeFormen(String s) => {
      _bau(s, const {}),
      _bau(s, _umschrift),
    };

/// Stimmt [eingabe] mit [antwort] oder einem der [aliase] überein?
///
/// DIE EINE STELLE, an der über richtig und falsch entschieden wird. Beide
/// Seiten gehen durch dieselbe Normalisierung — auch die Aliase, die deshalb
/// nicht mehr vornormalisiert im Datensatz stehen müssen.
bool eingabeStimmt(
  String eingabe,
  String antwort, {
  Iterable<String> aliase = const [],
}) {
  final formen = eingabeFormen(eingabe);
  // Eine leere Eingabe trifft sonst eine leere Antwort und wäre "richtig".
  if (formen.every((f) => f.isEmpty)) return false;
  if (formen.intersection(eingabeFormen(antwort)).isNotEmpty) return true;
  return aliase.any((a) => formen.intersection(eingabeFormen(a)).isNotEmpty);
}

/// Zeichen, die die Normalisierung nicht auf a-z zurückführen konnte.
///
/// Das Prüfwerkzeug zur Tabelle oben: Ein Zeichen, das weder zerlegt noch
/// eingetragen ist, bleibt stehen und erscheint hier. Leer heißt: Diese
/// Zeichenkette ist vollständig abgedeckt.
Set<String> ungedeckteZeichen(String s) => normalisiereEingabe(s)
    .split('')
    .where((c) => c.codeUnitAt(0) < 0x61 || c.codeUnitAt(0) > 0x7A)
    .toSet();
