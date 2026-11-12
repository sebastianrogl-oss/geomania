// Gängige alternative Schreibweisen für Ländernamen, die bei den
// Eingabe-Modi (flaggenQuizEingabe, umrissEingabe, hauptstaedteEingabe)
// zusätzlich zum offiziellen Namen als richtig akzeptiert werden.
// SCHREIBWEISE IST HIER GLEICHGÜLTIG. Die Aliase gehen durch dieselbe
// Normalisierung wie die Antwort selbst (siehe eingabeStimmt() in
// services/eingabe_vergleich.dart) — Umlaute, Akzente, Groß- und
// Kleinschreibung, Bindestriche und Leerzeichen spielen also keine Rolle.
//
// Die bestehenden Werte stehen trotzdem klein und ohne Umlaute da: Solange
// der Vergleich vornormalisierte Werte ERWARTETE, war das Pflicht, und daran
// jetzt etwas zu ändern wäre Arbeit ohne Wirkung. Ein neuer Alias darf
// einfach normal geschrieben werden.
const Map<String, List<String>> laenderAliase = {
  'US': ['usa', 'vereinigte staaten von amerika', 'amerika'],
  'GB': ['uk', 'grossbritannien', 'england', 'vereinigtes koenigreich'],
  'CZ': ['tschechische republik', 'tschechei'],
  'NL': ['holland'],
  'RU': ['russische foederation', 'russland'],
  'KR': ['suedkorea', 'republik korea'],
  'KP': ['nordkorea'],
  'CD': ['kongo kinshasa', 'demokratische republik kongo', 'dr kongo'],
  'CG': ['kongo brazzaville', 'republik kongo'],
  'CI': ['elfenbeinkueste'],
  'SZ': ['swasiland', 'eswatini'],
  'MK': ['mazedonien', 'nordmazedonien'],
  'TR': ['tuerkei', 'tuerkiye'],
  'AE': ['vae', 'vereinigte arabische emirate'],
  'MM': ['birma', 'burma'],
  'LK': ['ceylon'],
  'IR': ['persien'],
};
