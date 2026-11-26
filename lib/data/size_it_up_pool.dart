/// Die Länder, aus denen Size It Up seine Tagespaare zieht — mit ihrer
/// Formklasse.
///
/// ══ WIE DIESE LISTE ENTSTANDEN IST ═════════════════════════════════════════
///
/// Gemessen, nicht geschätzt: an den feinen Umrissen aus assets/geo, in der
/// flächentreuen Projektion, mit der auch die Bühne zeichnet. Für jedes Land
/// mit Flächenangabe in country_rankings.dart drei Werte:
///
///   Inselanteil   größter Ring / alle Ringe
///   Streckung     lange / kurze Seite des umgebenden Rechtecks
///   Füllgrad      Fläche / Fläche des umgebenden Rechtecks
///
/// AUFGENOMMEN wird, wer
///   - mindestens 20.000 km² hat (darunter Zwergstaaten, die auf der Bühne
///     neben einem dreimal so großen Partner zum Fleck werden),
///   - einen Umriss hat (Taiwan fehlt in den Geodaten),
///   - nicht zerstückelt ist: Inselanteil ≥ 0,55. Draussen bleiben damit
///     Indonesien, die Philippinen und die Salomonen — auf der Bühne eine
///     Punktwolke, deren Fläche niemand abschätzen kann. Japan (0,63) und
///     Neuseeland (0,56) bleiben: zwei, drei grosse Inseln liest man noch.
///
/// DIE FORMKLASSE entscheidet über erlaubte Paare (siehe
/// size_it_up_tagespaare.dart):
///   gestreckt   Streckung ≥ 2,4 ODER Füllgrad < 0,25 — Chile, Norwegen,
///               Japan, Kuba, Malaysia, Neuseeland …
///   kompakt     Streckung ≤ 1,4 UND Füllgrad ≥ 0,5 — Deutschland, Spanien,
///               Polen, Ägypten, Australien …
///   normal      alles dazwischen
///
/// Ein gestrecktes Land wird nie gegen ein kompaktes gestellt: Chile neben
/// Polen ist ein Formenrätsel, kein Flächenvergleich — das Auge misst Länge
/// statt Fläche, und die Runde wird zur Lotterie.
///
/// Ein Test (size_it_up_tagespaare_test.dart) misst die Werte gegen die
/// Umrisse nach. Ändern sich die Geodaten, fällt er auf, statt dass die Liste
/// still veraltet.
library;

enum SizeItUpForm { gestreckt, kompakt, normal }

const Map<String, SizeItUpForm> kSizeItUpPool = {
  // ── gestreckt (13) ────────────────────────────────────────────────────────
  'NO': SizeItUpForm.gestreckt, 'GR': SizeItUpForm.gestreckt,
  'CL': SizeItUpForm.gestreckt, 'EC': SizeItUpForm.gestreckt,
  'CU': SizeItUpForm.gestreckt, 'PA': SizeItUpForm.gestreckt,
  'JP': SizeItUpForm.gestreckt, 'MY': SizeItUpForm.gestreckt,
  'IL': SizeItUpForm.gestreckt, 'MA': SizeItUpForm.gestreckt,
  'MW': SizeItUpForm.gestreckt, 'TG': SizeItUpForm.gestreckt,
  'NZ': SizeItUpForm.gestreckt,

  // ── kompakt (48) ──────────────────────────────────────────────────────────
  'DE': SizeItUpForm.kompakt, 'ES': SizeItUpForm.kompakt,
  'BE': SizeItUpForm.kompakt, 'PL': SizeItUpForm.kompakt,
  'RS': SizeItUpForm.kompakt, 'BA': SizeItUpForm.kompakt,
  'BY': SizeItUpForm.kompakt, 'LT': SizeItUpForm.kompakt,
  'MK': SizeItUpForm.kompakt, 'BO': SizeItUpForm.kompakt,
  'UY': SizeItUpForm.kompakt, 'PY': SizeItUpForm.kompakt,
  'SR': SizeItUpForm.kompakt, 'GT': SizeItUpForm.kompakt,
  'NI': SizeItUpForm.kompakt, 'CN': SizeItUpForm.kompakt,
  'KH': SizeItUpForm.kompakt, 'SA': SizeItUpForm.kompakt,
  'IR': SizeItUpForm.kompakt, 'IQ': SizeItUpForm.kompakt,
  'SY': SizeItUpForm.kompakt, 'NG': SizeItUpForm.kompakt,
  'ET': SizeItUpForm.kompakt, 'EG': SizeItUpForm.kompakt,
  'ZA': SizeItUpForm.kompakt, 'KE': SizeItUpForm.kompakt,
  'TZ': SizeItUpForm.kompakt, 'DZ': SizeItUpForm.kompakt,
  'SN': SizeItUpForm.kompakt, 'CI': SizeItUpForm.kompakt,
  'AO': SizeItUpForm.kompakt, 'BF': SizeItUpForm.kompakt,
  'BI': SizeItUpForm.kompakt, 'BW': SizeItUpForm.kompakt,
  'CD': SizeItUpForm.kompakt, 'DJ': SizeItUpForm.kompakt,
  'GA': SizeItUpForm.kompakt, 'LS': SizeItUpForm.kompakt,
  'LY': SizeItUpForm.kompakt, 'MR': SizeItUpForm.kompakt,
  'NE': SizeItUpForm.kompakt, 'RW': SizeItUpForm.kompakt,
  'SD': SizeItUpForm.kompakt, 'SL': SizeItUpForm.kompakt,
  'UG': SizeItUpForm.kompakt,
  'ZM': SizeItUpForm.kompakt, 'ZW': SizeItUpForm.kompakt,
  'AU': SizeItUpForm.kompakt,

  // ── normal (86) ───────────────────────────────────────────────────────────
  'FR': SizeItUpForm.normal, 'GB': SizeItUpForm.normal,
  'IT': SizeItUpForm.normal, 'PT': SizeItUpForm.normal,
  'NL': SizeItUpForm.normal, 'CH': SizeItUpForm.normal,
  'AT': SizeItUpForm.normal, 'SE': SizeItUpForm.normal,
  'DK': SizeItUpForm.normal, 'FI': SizeItUpForm.normal,
  'CZ': SizeItUpForm.normal, 'HU': SizeItUpForm.normal,
  'RO': SizeItUpForm.normal, 'HR': SizeItUpForm.normal,
  'BG': SizeItUpForm.normal, 'UA': SizeItUpForm.normal,
  'RU': SizeItUpForm.normal, 'TR': SizeItUpForm.normal,
  'AL': SizeItUpForm.normal, 'EE': SizeItUpForm.normal,
  'IE': SizeItUpForm.normal, 'IS': SizeItUpForm.normal,
  'LV': SizeItUpForm.normal, 'MD': SizeItUpForm.normal,
  'SI': SizeItUpForm.normal, 'SK': SizeItUpForm.normal,
  'US': SizeItUpForm.normal, 'CA': SizeItUpForm.normal,
  'MX': SizeItUpForm.normal, 'BR': SizeItUpForm.normal,
  'AR': SizeItUpForm.normal, 'CO': SizeItUpForm.normal,
  'PE': SizeItUpForm.normal, 'VE': SizeItUpForm.normal,
  'GY': SizeItUpForm.normal, 'DO': SizeItUpForm.normal,
  'HT': SizeItUpForm.normal, 'HN': SizeItUpForm.normal,
  'SV': SizeItUpForm.normal, 'CR': SizeItUpForm.normal,
  'BZ': SizeItUpForm.normal, 'IN': SizeItUpForm.normal,
  'KR': SizeItUpForm.normal, 'TH': SizeItUpForm.normal,
  'VN': SizeItUpForm.normal, 'PK': SizeItUpForm.normal,
  'BD': SizeItUpForm.normal, 'NP': SizeItUpForm.normal,
  'MM': SizeItUpForm.normal, 'KZ': SizeItUpForm.normal,
  'UZ': SizeItUpForm.normal, 'GE': SizeItUpForm.normal,
  'AM': SizeItUpForm.normal, 'AZ': SizeItUpForm.normal,
  'AF': SizeItUpForm.normal, 'KG': SizeItUpForm.normal,
  'TJ': SizeItUpForm.normal, 'TM': SizeItUpForm.normal,
  'MN': SizeItUpForm.normal, 'KP': SizeItUpForm.normal,
  'LA': SizeItUpForm.normal, 'BT': SizeItUpForm.normal,
  'LK': SizeItUpForm.normal, 'AE': SizeItUpForm.normal,
  'JO': SizeItUpForm.normal, 'OM': SizeItUpForm.normal,
  'YE': SizeItUpForm.normal, 'GH': SizeItUpForm.normal,
  'TN': SizeItUpForm.normal, 'CM': SizeItUpForm.normal,
  'MG': SizeItUpForm.normal, 'BJ': SizeItUpForm.normal,
  'CF': SizeItUpForm.normal, 'CG': SizeItUpForm.normal,
  'ER': SizeItUpForm.normal, 'GN': SizeItUpForm.normal,
  'GQ': SizeItUpForm.normal, 'GW': SizeItUpForm.normal,
  'LR': SizeItUpForm.normal, 'ML': SizeItUpForm.normal,
  'MZ': SizeItUpForm.normal, 'NA': SizeItUpForm.normal,
  'SO': SizeItUpForm.normal, 'TD': SizeItUpForm.normal,
  'PG': SizeItUpForm.normal, 'SS': SizeItUpForm.normal,
};
