import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// ── Vollständigkeit der englischen Fassung ───────────────────────────────────
//
// Die App übersetzt zur Laufzeit: t('Deutscher Text') schlägt in einer Tabelle
// nach und gibt den deutschen Text UNVERÄNDERT zurück, wenn kein Eintrag da
// ist (siehe lib/l10n/uebersetzungen.dart). Das ist der richtige Rückfall —
// aber es heißt auch, dass eine fehlende Übersetzung nirgends auffällt. Kein
// Fehler, kein Absturz, nur ein deutscher Satz mitten im englischen Spiel,
// den nur sieht, wer die App auf Englisch spielt und genau an diese Stelle
// kommt.
//
// Besonders tückisch ist der Fall, bei dem der DEUTSCHE Text geändert wird:
// Dann ist der Schlüssel ein anderer, der alte Eintrag läuft ins Leere, und
// die Stelle fällt auf Deutsch zurück, obwohl eine Übersetzung existiert. Beim
// Schreiben dieses Tests war genau das im Zurücksetzen-Dialog der
// Einstellungen passiert — der deutsche Text hatte einen Satz über die Cloud
// dazubekommen.
//
// Geprüft wird gegen den QUELLTEXT, nicht gegen die laufende App: Die
// t()-Aufrufe mit festem Text stehen alle im Code, und nur die lassen sich
// überhaupt vollständig aufzählen. Dasselbe Vorgehen wie in
// audio_kategorie_test.dart.

/// Ein Dart-String-Literal, einfach oder doppelt bequotet, ohne Zeilenumbruch.
const _kLiteral =
    r"""(?:'(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")""";

/// Eine Kette benachbarter Literale. Dart fügt die zusammen ('a' 'b' == 'ab'),
/// und genau so stehen die langen Anleitungstexte im Code — ohne diese Regel
/// wäre jeder davon ein falscher Treffer.
const _kKette = '$_kLiteral(?:\\s*$_kLiteral)*';

/// Inhalt einer Literalkette, mit aufgelösten Escapes.
///
/// Beide Seiten (Aufruf und Tabellenschlüssel) gehen durch dieselbe Funktion:
/// 'Los geht\'s' und "Los geht's" sind zur Laufzeit derselbe String und
/// dürfen hier nicht als zwei verschiedene gelten.
String _inhalt(String kette) {
  final teile = RegExp(_kLiteral).allMatches(kette);
  final roh = teile.map((m) => m[0]!.substring(1, m[0]!.length - 1)).join();
  return roh
      .replaceAll(r'\n', '\n')
      .replaceAllMapped(RegExp(r"""\\(['"$\\])"""), (m) => m[1]!);
}

/// Entfernt Zeilen-Kommentare, ohne // innerhalb von Strings zu treffen.
String _ohneKommentare(String quelle) => quelle
    .split('\n')
    .map((zeile) {
      String? inString;
      var escaped = false;
      for (var i = 0; i < zeile.length; i++) {
        final c = zeile[i];
        if (escaped) {
          escaped = false;
          continue;
        }
        if (c == r'\') {
          escaped = true;
          continue;
        }
        if (inString != null) {
          if (c == inString) inString = null;
          continue;
        }
        if (c == "'" || c == '"') {
          inString = c;
          continue;
        }
        if (c == '/' && i + 1 < zeile.length && zeile[i + 1] == '/') {
          return zeile.substring(0, i);
        }
      }
      return zeile;
    })
    .join('\n');

/// Nur im Debug-Bereich der Einstellungen erreichbar und darum bewusst ohne
/// englische Fassung.
///
/// Namentlich und nicht über ein Muster: Wer hier etwas hinzufügt, trifft eine
/// Entscheidung und schreibt sie hin. Ein Muster wie "enthält (Debug)" würde
/// stillschweigend auch echte Lücken verschlucken, die zufällig so heißen.
const _kNurDebug = {
  // Beide nur aus _urgesteinVerleihen/_urgesteinEntziehen, den Debug-Knöpfen,
  // mit denen sich der Urgestein-Ablauf mehrfach durchspielen lässt.
  'Urgestein war schon verliehen',
  'Urgestein entzogen',
  'Testmodus: bestimmtes Land/Modus öffnen',
};

/// Erkennt die mit "(Debug)" bzw. "DEBUG" beschrifteten Bedienelemente, die
/// nur in kDebugMode im Baum stehen.
bool _istDebugBeschriftung(String s) =>
    s.contains('(Debug)') || s == 'DEBUG';

List<File> _dartDateien(String wurzel) => Directory(wurzel)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    // lib/backups ist abgelegter Code und läuft nicht.
    .where((f) => !f.path.replaceAll(r'\', '/').contains('lib/backups/'))
    .toList();

void main() {
  final dateien = _dartDateien('lib');
  bool istL10n(File f) => f.path.replaceAll(r'\', '/').contains('lib/l10n/');

  // ── Die Schlüssel der Tabelle: linke Seite jedes Map-Eintrags ──
  final vorhanden = <String>{};
  for (final f in dateien.where(istL10n)) {
    final quelle = _ohneKommentare(f.readAsStringSync());
    for (final m in RegExp('($_kKette)\\s*:').allMatches(quelle)) {
      vorhanden.add(_inhalt(m[1]!));
    }
  }

  // ── Die Aufrufe: t('...') mit festem Text ──
  final benutzt = <String, List<String>>{};
  for (final f in dateien) {
    final quelle = _ohneKommentare(f.readAsStringSync());
    for (final m in RegExp('\\bt\\(\\s*($_kKette)').allMatches(quelle)) {
      final schluessel = _inhalt(m[1]!);
      if (schluessel.isEmpty) continue;
      final zeile = quelle.substring(0, m.start).split('\n').length;
      final pfad = f.path.replaceAll(r'\', '/').replaceAll(RegExp(r'^.*/lib/'), 'lib/');
      benutzt.putIfAbsent(schluessel, () => []).add('$pfad:$zeile');
    }
  }

  test('der Scanner findet überhaupt etwas', () {
    // Ohne diesen Test wäre ein kaputter Ausdruck oben ein grüner Lauf, der
    // nichts prüft.
    expect(vorhanden.length, greaterThan(1000),
        reason: 'Tabellen-Schlüssel nicht erkannt');
    expect(benutzt.length, greaterThan(400),
        reason: 't()-Aufrufe nicht erkannt');
  });

  test('jeder t()-Aufruf mit festem Text hat eine englische Fassung', () {
    final fehlend = benutzt.keys
        .where((k) => !vorhanden.contains(k))
        .where((k) => !_kNurDebug.contains(k))
        .where((k) => !_istDebugBeschriftung(k))
        .toList()
      ..sort();

    expect(
      fehlend,
      isEmpty,
      reason: 'Ohne englische Fassung — Eintrag in lib/l10n ergänzen:\n'
          '${fehlend.map((k) => '  "$k"\n      ${benutzt[k]!.take(2).join(', ')}').join('\n')}',
    );
  });

  test('die Debug-Ausnahmen sind noch da, wo sie laut Liste stehen', () {
    // Eine Ausnahmeliste, die auf nichts mehr zeigt, ist ein stiller
    // Freifahrtschein für den nächsten Text, der zufällig so heißt.
    for (final s in _kNurDebug) {
      expect(benutzt.containsKey(s), isTrue,
          reason: '"$s" kommt nicht mehr vor — Ausnahme aus _kNurDebug '
              'entfernen');
      expect(vorhanden.contains(s), isFalse,
          reason: '"$s" hat jetzt eine Übersetzung — Ausnahme aus _kNurDebug '
              'entfernen');
    }
  });

  test('die Kategorie-Labels der Spielmodi sind vollständig', () {
    // Sie stehen nicht als t()-Literal im Code, sondern als Feld labelDe
    // einer RankingCategory bzw. _SpielKategorie und gehen erst über einen
    // Getter durch t() — der Scan oben sieht sie deshalb nicht. Es sind
    // zugleich die Texte, die am sichtbarsten sind: Sie stehen als
    // Überschrift über jeder Higher/Lower- und Ranking-Runde.
    final quellen = [
      File('lib/data/country_rankings.dart').readAsStringSync(),
      File('lib/services/station_session_service.dart').readAsStringSync(),
    ];
    final labels = <String>{};
    for (final q in quellen) {
      for (final m in RegExp("labelDe: '([^']+)'").allMatches(q)) {
        labels.add(m[1]!);
      }
      // _SpielKategorie('id', 'Label', 'Einheit', …)
      for (final m
          in RegExp(r"_SpielKategorie\('[^']+', '([^']+)', '([^']*)'")
              .allMatches(q)) {
        labels.add(m[1]!);
        if (m[2]!.isNotEmpty) labels.add(m[2]!);
      }
    }
    expect(labels.length, greaterThan(20), reason: 'Labels nicht erkannt');
    final fehlend = labels.where((l) => !vorhanden.contains(l)).toList()..sort();
    expect(fehlend, isEmpty,
        reason: 'Kategorie-Label ohne englische Fassung: $fehlend');
  });
}
