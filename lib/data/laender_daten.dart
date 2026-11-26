// Zusatzdaten für Kategorien die nicht in CountryRanking enthalten sind.
// Quellen: Ookla Speedtest Index 2023, Transparency International CPI 2023,
//          RSF World Press Freedom Index 2023, World Happiness Report 2024,
//          UNWTO 2023, SIPRI 2023, UN World Urbanization 2023,
//          World Bank 2023, Global Forest Watch 2023, IRENA 2023.

// ── Internetgeschwindigkeit (Mbps, Ookla Download-Median 2023) ────────────────
const Map<String, double> internetGeschwindigkeit = {
  // Europa – Top
  'SG': 292.0, 'HK': 280.0, 'CH': 245.0, 'DK': 230.0, 'NO': 220.0,
  'LU': 175.0, 'SE': 215.0, 'FR': 210.0, 'NL': 205.0, 'KR': 200.0,
  'FI': 198.0, 'AT': 190.0, 'BE': 185.0, 'DE': 180.0, 'IE': 170.0,
  'GB': 165.0, 'US': 160.0, 'IS': 160.0, 'LI': 200.0, 'MC': 180.0,
  'AD': 120.0, 'SM': 100.0, 'JP': 155.0, 'AU': 150.0, 'CA': 145.0,
  'NZ': 140.0, 'ES': 135.0, 'PT': 130.0, 'CZ': 125.0, 'PL': 120.0,
  'IT': 115.0, 'HU': 110.0, 'SK': 105.0, 'RO': 100.0, 'HR':  95.0,
  'IL':  90.0, 'BG':  90.0, 'GR':  85.0, 'MT':  85.0, 'AE':  85.0,
  'EE': 120.0, 'LV': 105.0, 'LT': 110.0, 'SI':  95.0, 'CY':  75.0,
  'SA':  80.0, 'TR':  75.0, 'RS':  70.0, 'RU':  70.0, 'MD':  55.0,
  'BA':  45.0, 'UA':  50.0, 'BY':  48.0, 'ME':  40.0, 'MK':  38.0,
  'AL':  35.0, 'XK':  32.0,
  // Nordamerika
  'CN':  65.0, 'BR':  60.0, 'AR':  55.0, 'MX':  50.0,
  'CR':  22.0, 'PA':  20.0, 'BS':  22.0, 'BB':  28.0, 'TT':  25.0,
  'DO':  18.0, 'JM':  16.0, 'BZ':  18.0, 'SV':  14.0, 'GT':  15.0,
  'HN':  12.0, 'NI':  10.0, 'CU':   5.0, 'HT':   4.0, 'LC':  20.0,
  'VC':  18.0, 'GD':  19.0, 'AG':  17.0, 'DM':  15.0, 'KN':  16.0,
  // Südamerika
  'UY':  40.0, 'CO':  45.0, 'PE':  35.0, 'EC':  25.0,
  'GY':  12.0, 'SR':  10.0, 'VE':   8.0, 'BO':  15.0, 'PY':  18.0,
  // Afrika
  'ZA':  45.0, 'MU':  25.0, 'SC':  20.0, 'NG':  25.0,
  'TN':  25.0, 'RW':  18.0, 'SN':   7.0, 'CV':  12.0, 'KE':  22.0,
  'MA':  30.0, 'EG':  20.0, 'GA':  10.0, 'CI':   8.0, 'GH':   8.0,
  'AO':   8.0, 'ZM':   6.0, 'ZW':   5.0, 'UG':   7.0, 'TZ':   6.0,
  'MZ':   5.0, 'MG':   4.0, 'MW':   4.0, 'NA':   7.0, 'BW':   8.0,
  'CM':   6.0, 'CG':   6.0, 'LS':   5.0, 'SZ':   6.0, 'GQ':   8.0,
  'MR':   4.0, 'LY':  10.0, 'SD':   8.0, 'DJ':   4.0, 'ER':   1.5,
  'ST':   8.0, 'KM':   5.0, 'GM':   5.0, 'GW':   3.0, 'GN':   4.0,
  'SL':   3.5, 'LR':   3.0, 'TG':   5.0, 'BJ':   4.5, 'BF':   3.5,
  'ML':   4.0, 'NE':   3.0, 'TD':   2.5, 'CF':   2.0, 'BI':   3.0,
  'ET':   8.0, 'SS':   3.0, 'SO':   2.0, 'CD':   5.0,
  // Asien
  'TW': 155.0, 'MY':  80.0, 'QA':  90.0, 'KW':  70.0, 'BH':  80.0,
  'BN':  45.0, 'OM':  55.0, 'KZ':  35.0, 'UZ':  20.0, 'GE':  30.0,
  'AM':  22.0, 'AZ':  25.0, 'JO':  22.0, 'LB':  18.0, 'PS':  12.0,
  'MN':  18.0, 'NP':  10.0, 'LK':  20.0, 'MV':  20.0, 'BT':  15.0,
  'TL':   5.0, 'KH':  15.0, 'LA':  12.0, 'MM':   8.0, 'IQ':  12.0,
  'IR':   8.0, 'SY':   4.0, 'YE':   3.0, 'AF':   5.0, 'PK':  18.0,
  'IN':  40.0, 'BD':  15.0, 'TH':  38.0, 'VN':  35.0, 'ID':  30.0,
  'PH':  28.0, 'KP':   1.0, 'TM':  15.0, 'TJ':  12.0, 'KG':  15.0,
  // Ozeanien
  'FJ':  18.0, 'PG':   5.0, 'WS':  10.0, 'TO':   8.0, 'VU':   6.0,
  'SB':   5.0, 'KI':   4.0, 'FM':   5.0, 'PW':   8.0, 'MH':   5.0,
  'NR':   6.0, 'TV':   4.0,
};

// ── Korruption (Transparency International CPI 2023, umgerechnet) ────────────
//
// ZWEI MAPS, EIN DATENSATZ — und zwar mit Absicht:
//
// Der Rohdatensatz von Transparency International ist der CPI: 0-100, wobei
// ein HOHER Wert WENIG Korruption bedeutet (Dänemark 90, Somalia 11). Genau
// das war im Spiel das Problem — die Kategorie heißt "Korruption", und ein
// Spieler liest einen hohen Wert als "viel Korruption". Bei Higher/Lower und
// beim Sortieren wurde damit intuitiv richtiges Raten als falsch gewertet.
//
// [cpiTransparency] bleibt deshalb unangetastet der Rohdatensatz, damit ein
// späterer Jahrgang 1:1 gegen die Veröffentlichung abgeglichen werden kann.
// [korruptionsIndex] — das, was das Spiel benutzt — ist daraus abgeleitet:
//
//     korruptionsIndex = 100 - CPI
//
// Die Umkehrung ist exakt "100 minus Wert" und nichts Angepassteres, weil der
// CPI per Definition auf der GESCHLOSSENEN Skala 0-100 lebt: 100 heißt "frei
// von Korruption", 0 heißt "durch und durch korrupt". Die tatsächlich belegte
// Spanne (11 bis 90) ist nur, was die Welt gerade hergibt, nicht die Skala
// selbst — an ihr zu normieren würde die Länder gegeneinander verzerren und
// wäre bei jedem neuen Jahrgang eine andere Rechnung.
//
// Nach der Umkehrung liegt die Spanne bei 10 (Dänemark) bis 89 (Somalia), und
// ein hoher Wert heißt jetzt: mehr Korruption.
//
// Quelle: Transparency International, Corruption Perceptions Index 2023.
const Map<String, double> cpiTransparency = {
  // Top Europa
  'DK': 90.0, 'FI': 87.0, 'NZ': 85.0, 'NO': 84.0, 'SE': 83.0,
  'SG': 83.0, 'CH': 82.0, 'NL': 80.0, 'LU': 78.0, 'DE': 78.0,
  'IS': 77.0, 'LI': 80.0, 'MC': 75.0, 'AD': 72.0, 'SM': 70.0,
  'HK': 75.0, 'AT': 74.0, 'CA': 74.0, 'AU': 73.0, 'BE': 73.0,
  'JP': 73.0, 'IE': 72.0, 'GB': 71.0, 'FR': 71.0, 'EE': 74.0,
  'US': 69.0, 'AE': 68.0, 'IL': 62.0, 'PT': 62.0, 'KR': 63.0,
  'CZ': 57.0, 'LT': 63.0, 'IT': 56.0, 'PL': 54.0, 'SA': 52.0,
  'HR': 50.0, 'SK': 53.0, 'LV': 59.0, 'QA': 58.0, 'BT': 68.0,
  'RO': 46.0, 'HU': 43.0, 'CN': 45.0, 'CY': 53.0, 'MT': 51.0,
  'SI': 57.0, 'GR': 49.0, 'ZA': 41.0, 'IN': 40.0, 'VN': 41.0,
  'TR': 36.0, 'BR': 38.0, 'ET': 38.0, 'AR': 37.0, 'TH': 35.0,
  'EG': 35.0, 'ID': 34.0, 'PH': 33.0, 'MX': 31.0, 'KE': 31.0,
  'RU': 26.0, 'PK': 29.0, 'BD': 25.0, 'NG': 24.0, 'MM': 23.0,
  'CD': 20.0, 'AF': 16.0, 'SS': 13.0, 'SO': 11.0,
  // Weitere Europa
  'RS': 36.0, 'UA': 33.0, 'BY': 41.0, 'MD': 34.0, 'ME': 44.0,
  'MK': 40.0, 'AL': 36.0, 'XK': 35.0, 'BA': 34.0,
  // Nordamerika / Karibik
  'CU': 46.0, 'CR': 54.0, 'BB': 65.0, 'BS': 52.0, 'JM': 44.0,
  'TT': 40.0, 'DO': 34.0, 'PA': 36.0, 'BZ': 31.0, 'SV': 33.0,
  'GT': 24.0, 'HN': 23.0, 'NI': 19.0, 'HT': 17.0,
  // Südamerika
  'UY': 73.0, 'CL': 67.0, 'CO': 39.0, 'PE': 36.0, 'GY': 40.0,
  'SR': 38.0, 'EC': 34.0, 'BO': 31.0, 'PY': 28.0, 'VE': 13.0,
  // Afrika
  'TW': 67.0, 'RW': 53.0, 'CV': 58.0, 'BW': 60.0, 'SC': 70.0,
  'MU': 55.0, 'NA': 49.0, 'GH': 45.0, 'SN': 43.0, 'LS': 42.0,
  'MA': 38.0, 'TN': 40.0, 'ZM': 33.0, 'SL': 33.0, 'MG': 26.0,
  'LR': 28.0, 'CI': 32.0, 'TG': 30.0, 'DJ': 30.0, 'MR': 28.0,
  'BJ': 43.0, 'MW': 34.0, 'GN': 25.0, 'GM': 34.0, 'AO': 28.0,
  'SZ': 34.0, 'UG': 26.0, 'ZW': 23.0, 'MZ': 26.0, 'CM': 25.0,
  'GA': 28.0, 'NE': 30.0, 'ML': 29.0, 'BF': 28.0, 'ER': 22.0,
  'GW': 22.0, 'BI': 19.0, 'SD': 20.0, 'LY': 18.0, 'TZ': 38.0,
  'CG': 22.0, 'TD': 19.0, 'CF': 18.0,
  // Asien (zusätzlich)
  'KP': 18.0, 'BN': 55.0, 'TL': 42.0, 'MV': 40.0, 'KW': 45.0,
  'BH': 42.0, 'OM': 53.0, 'YE': 15.0, 'UZ': 33.0, 'KZ': 35.0,
  'TM': 18.0, 'AZ': 27.0, 'GE': 56.0, 'AM': 47.0, 'TJ': 20.0,
  'KG': 26.0, 'MN': 35.0, 'NP': 35.0, 'LK': 33.0, 'IQ': 23.0,
  'IR': 25.0, 'SY': 13.0, 'JO': 48.0, 'LB': 24.0, 'KH': 22.0,
  'LA': 28.0, 'MY': 50.0,
  // Ozeanien
  'FJ': 52.0, 'PG': 28.0, 'WS': 52.0, 'TO': 60.0, 'VU': 42.0,
  'SB': 42.0, 'PW': 55.0, 'MH': 52.0, 'NR': 45.0, 'TV': 48.0,
  'KI': 40.0, 'FM': 42.0,
};

/// Korruptionsniveau 0-100: HOHER Wert = VIEL Korruption (umgekehrter CPI).
///
/// Das ist die Map, die das Spiel benutzt — die Begründung steht über
/// [cpiTransparency]. `final` statt `const`, weil sie berechnet wird; sie
/// wird nur gelesen und hat keine const-Verwendungsstelle.
final Map<String, double> korruptionsIndex = {
  for (final e in cpiTransparency.entries) e.key: 100.0 - e.value,
};

// ── Pressefreiheitsindex (RSF 0-100, höher = mehr Freiheit) ──────────────────
const Map<String, double> pressefreiheit = {
  // Top Europa
  'NO': 95.0, 'DK': 89.0, 'SE': 88.0, 'FI': 87.0, 'NL': 86.0,
  'IS': 85.0, 'IE': 84.0, 'PT': 82.0, 'LV': 78.0, 'EE': 83.0,
  'LT': 80.0, 'CH': 81.0, 'AT': 80.0, 'BE': 79.0, 'DE': 78.0,
  'NZ': 77.0, 'AU': 76.0, 'CA': 75.0, 'LU': 74.0, 'LI': 74.0,
  'SI': 72.0, 'MC': 72.0, 'SM': 70.0, 'AD': 68.0, 'GB': 70.0,
  'US': 66.0, 'FR': 68.0, 'ES': 65.0, 'BB': 72.0, 'BS': 65.0,
  'CV': 72.0, 'UY': 72.0, 'CY': 65.0, 'MT': 62.0, 'IT': 63.0,
  'IL': 62.0, 'CZ': 62.0, 'SK': 60.0, 'JP': 60.0, 'GR': 55.0,
  'KR': 57.0, 'PL': 55.0, 'RO': 53.0, 'HR': 62.0, 'AR': 52.0,
  'ZA': 50.0, 'BG': 52.0, 'NP': 52.0, 'TW': 68.0, 'GE': 62.0,
  'PH': 45.0, 'ID': 43.0, 'KE': 42.0, 'HU': 42.0, 'BR': 48.0,
  'IN': 38.0, 'NG': 38.0, 'MX': 35.0, 'TH': 32.0, 'BD': 30.0,
  'TR': 28.0, 'PK': 28.0, 'ET': 28.0, 'SA': 20.0, 'EG': 24.0,
  'RU': 22.0, 'CN': 22.0, 'VN': 25.0, 'AF': 18.0, 'SS': 15.0,
  'KP':  2.0,
  // Weitere Europa
  'RS': 48.0, 'BA': 50.0, 'ME': 52.0, 'MK': 48.0, 'AL': 45.0,
  'XK': 44.0, 'MD': 50.0, 'UA': 38.0, 'BY': 15.0,
  // Nordamerika / Karibik
  'CR': 62.0, 'JM': 55.0, 'TT': 55.0, 'LC': 68.0, 'GD': 65.0,
  'DM': 66.0, 'AG': 64.0, 'KN': 63.0, 'VC': 65.0, 'BZ': 52.0,
  'PA': 48.0, 'DO': 45.0, 'SV': 40.0, 'GT': 38.0, 'HN': 32.0,
  'CU': 18.0, 'NI': 20.0, 'HT': 25.0,
  // Südamerika
  'CL': 65.0, 'GY': 52.0, 'SR': 48.0, 'CO': 42.0, 'PE': 45.0,
  'EC': 40.0, 'BO': 42.0, 'PY': 38.0, 'VE': 22.0,
  // Afrika
  'MU': 55.0, 'SC': 58.0, 'BW': 55.0, 'NA': 50.0, 'GH': 58.0,
  'SN': 55.0, 'LS': 48.0, 'GA': 30.0, 'MA': 38.0, 'TN': 42.0,
  'CI': 32.0, 'MG': 40.0, 'MZ': 35.0, 'TZ': 42.0, 'UG': 35.0,
  'ZM': 38.0, 'ZW': 28.0, 'BI': 22.0, 'ML': 32.0, 'NE': 35.0,
  'BF': 30.0, 'TD': 18.0, 'GN': 28.0, 'SL': 45.0, 'LR': 42.0,
  'GM': 45.0, 'ER':  5.0, 'LY': 18.0, 'SD': 15.0, 'CM': 28.0,
  'RW': 30.0, 'AO': 25.0, 'CD': 20.0, 'CG': 28.0,
  // Asien (zusätzlich)
  'AE': 28.0, 'BT': 48.0, 'MN': 55.0, 'LK': 42.0, 'MV': 38.0,
  'BN': 30.0, 'KH': 22.0, 'LA': 20.0, 'MM': 18.0, 'TL': 55.0,
  'MY': 52.0, 'KZ': 28.0, 'UZ': 22.0, 'TM': 12.0, 'KG': 38.0,
  'TJ': 18.0, 'AM': 48.0, 'AZ': 25.0, 'IQ': 25.0, 'IR': 15.0,
  'SY': 10.0, 'YE': 12.0, 'JO': 35.0, 'LB': 30.0, 'QA': 32.0,
  'KW': 38.0, 'BH': 25.0, 'OM': 30.0,
  // Ozeanien
  'FJ': 58.0, 'PG': 48.0, 'WS': 62.0, 'TO': 60.0, 'VU': 55.0,
  'SB': 52.0, 'PW': 58.0, 'FM': 55.0, 'MH': 52.0, 'NR': 50.0,
  'TV': 55.0, 'KI': 52.0,
};

// ── Glücksindex (World Happiness Report 2024, Score 0-10) ─────────────────────
const Map<String, double> gluecksIndex = {
  // Top Europa
  'FI': 7.74, 'DK': 7.58, 'IS': 7.53, 'LI': 7.10, 'SE': 7.35,
  'IL': 7.34, 'NL': 7.32, 'NO': 7.30, 'LU': 7.12, 'CH': 7.06,
  'AU': 7.06, 'NZ': 7.03, 'CA': 6.90, 'AT': 6.90, 'BE': 6.78,
  'IE': 6.77, 'CZ': 6.73, 'US': 6.73, 'AE': 6.73, 'GB': 6.72,
  'DE': 6.67, 'FR': 6.61, 'SM': 6.90, 'AD': 6.80, 'MC': 7.00,
  'MT': 6.74, 'SG': 6.52, 'SI': 6.60, 'SK': 6.45, 'ES': 6.41,
  'IT': 6.40, 'SA': 6.36, 'CR': 6.51, 'MX': 6.33, 'CL': 6.31,
  'PT': 6.27, 'BR': 6.24, 'GT': 6.15, 'CO': 6.26, 'QA': 6.38,
  'JP': 6.06, 'TH': 5.99, 'PH': 5.98, 'VN': 5.97, 'KR': 5.95,
  'AR': 5.90, 'CN': 5.82, 'UZ': 5.99, 'RO': 6.02, 'BZ': 6.02,
  'KW': 6.10, 'HU': 5.95, 'PL': 6.24, 'PA': 6.18, 'CY': 6.18,
  'BS': 6.05, 'TW': 6.48,
  // Weitere Europa
  'EE': 6.40, 'LT': 6.25, 'LV': 6.18, 'UY': 6.40, 'GR': 5.93,
  'HR': 5.80, 'RS': 5.40, 'ME': 5.35, 'MK': 5.25, 'MD': 5.63,
  'BG': 5.10, 'XK': 5.10, 'BY': 5.08, 'BA': 5.05, 'AL': 4.97,
  'UA': 4.78,
  // Nordamerika / Karibik
  'JM': 5.73, 'BB': 6.12, 'TT': 5.88, 'NI': 5.92, 'SV': 5.88,
  'DO': 5.58, 'CU': 5.65, 'LC': 6.00, 'GD': 5.95, 'DM': 5.90,
  'AG': 5.85, 'KN': 5.80, 'VC': 5.78, 'HN': 5.35, 'HT': 3.62,
  // Südamerika
  'PY': 5.95, 'EC': 5.67, 'BO': 5.74, 'GY': 5.48, 'SR': 5.58,
  'PE': 5.84, 'VE': 4.72,
  // Afrika
  'MU': 5.75, 'SC': 5.85, 'CV': 5.48, 'GH': 4.90, 'NA': 4.64,
  'ZA': 5.53, 'MA': 5.28, 'CI': 4.68, 'SN': 4.82, 'GA': 4.38,
  'ML': 4.52, 'TN': 5.10, 'BJ': 4.25, 'TG': 4.18, 'KE': 4.91,
  'MR': 4.12, 'GM': 4.35, 'GQ': 4.10, 'ZM': 4.35, 'NE': 4.35,
  'BF': 4.22, 'CM': 4.05, 'AO': 4.05, 'UG': 4.15, 'DJ': 3.85,
  'CG': 3.85, 'LY': 4.35, 'MG': 3.78, 'TZ': 3.70, 'GN': 3.85,
  'ZW': 3.98, 'SZ': 3.98, 'RW': 3.75, 'LR': 3.82, 'SL': 3.75,
  'GW': 3.95, 'BI': 3.35, 'LS': 3.65, 'MW': 3.62, 'MZ': 3.65,
  'BW': 3.52, 'TD': 3.25, 'ER': 3.50, 'SD': 3.85, 'SS': 3.30,
  'CF': 3.00, 'NG': 4.48, 'ET': 4.19, 'IN': 4.02, 'TR': 4.61,
  'EG': 4.17, 'BD': 3.81, 'CD': 3.20, 'AF': 2.85, 'KP': 2.80,
  'LB': 2.95, 'PK': 4.71,
  // Asien (zusätzlich)
  'BT': 5.08, 'MN': 5.28, 'NP': 4.72, 'LK': 4.33, 'MV': 5.20,
  'BN': 5.75, 'KH': 4.62, 'LA': 4.55, 'MM': 4.30, 'TL': 4.38,
  'MY': 5.72, 'KZ': 5.55, 'TM': 4.85, 'KG': 5.35, 'TJ': 5.10,
  'AM': 5.40, 'GE': 5.30, 'AZ': 5.22, 'IQ': 4.35, 'IR': 4.52,
  'SY': 3.46, 'YE': 3.38, 'JO': 4.60, 'BH': 5.48, 'OM': 5.62,
  'PS': 4.08,
  // Ozeanien
  'FJ': 5.48, 'PG': 4.28, 'VU': 6.15, 'WS': 5.55, 'TO': 5.40,
  'SB': 5.25, 'PW': 5.80, 'FM': 5.50, 'MH': 5.30, 'NR': 5.40,
  'TV': 5.35, 'KI': 5.20,
};

// ── Tourismuseinnahmen (Mrd. USD, UNWTO 2023) ─────────────────────────────────
const Map<String, double> tourismusEinnahmen = {
  // Top Destinationen
  'US': 215.0, 'ES':  92.0, 'FR':  74.0, 'AU':  65.0, 'IT':  58.0,
  'TR':  54.0, 'TH':  52.0, 'DE':  48.0, 'GB':  46.0, 'JP':  44.0,
  'MX':  42.0, 'AE':  40.0, 'CN':  38.0, 'AT':  36.0, 'SA':  30.0,
  'HK':  28.0, 'SG':  26.0, 'PT':  24.0, 'CH':  25.0, 'NL':  24.0,
  'GR':  22.0, 'KR':  22.0, 'MY':  15.0, 'TW':  12.0, 'HR':  14.0,
  'EG':  14.0, 'IN':  20.0, 'CA':  19.0, 'BR':  18.0, 'PL':  16.0,
  'ID':  13.0, 'MA':  12.0, 'VN':   8.0, 'BE':  14.0, 'SE':  13.0,
  'RU':  11.0, 'NO':  12.0, 'CZ':  10.0, 'DK':  11.0, 'AR':  10.0,
  'PH':   9.0, 'ZA':   9.0, 'JO':   3.8, 'FI':   8.0, 'QA':   3.8,
  'GE':   2.8, 'AZ':   2.0, 'LB':   0.5,
  // Europa (zusätzlich)
  'EE':   1.8, 'LV':   1.5, 'LT':   1.6, 'SI':   2.8, 'BG':   3.2,
  'RS':   1.8, 'BA':   0.8, 'ME':   1.2, 'MK':   0.5, 'AL':   1.8,
  'XK':   0.3, 'MD':   0.4, 'UA':   1.5, 'BY':   0.8, 'CY':   3.0,
  'MT':   2.0, 'RO':   1.8, 'HU':   5.2, 'IS':   2.5, 'MC':   1.5,
  'AD':   0.5, 'SK':   2.8,
  // Nordamerika / Karibik
  'DO':   7.5, 'CR':   2.5, 'PA':   3.2, 'CU':   2.8, 'BS':   2.8,
  'BB':   0.7, 'TT':   0.8, 'JM':   2.0, 'GT':   1.6, 'BZ':   0.5,
  'HN':   0.8, 'SV':   0.6, 'NI':   0.4, 'HT':   0.2, 'LC':   0.4,
  // Südamerika
  'CL':   2.8, 'CO':   4.2, 'PE':   3.8, 'EC':   1.8, 'UY':   1.5,
  'VE':   0.3, 'BO':   0.6, 'PY':   0.5, 'GY':   0.2, 'SR':   0.1,
  // Afrika
  'TZ':   2.2, 'MU':   1.4, 'SC':   0.6, 'NA':   0.4, 'RW':   0.5,
  'BW':   0.3, 'CV':   0.4, 'GH':   0.8, 'SN':   0.9, 'TN':   1.2,
  'UG':   0.6, 'ZM':   0.4, 'ZW':   0.3, 'MG':   0.4, 'CI':   0.5,
  'MZ':   0.3, 'CM':   0.3, 'AO':   0.2, 'LY':   0.2, 'SD':   0.1,
  'KE':   3.0, 'NG':   2.0, 'PK':   1.5, 'ET':   1.0, 'BD':   0.5,
  'CD':   0.05,
  // Asien (zusätzlich)
  'BH':   1.5, 'KW':   0.6, 'OM':   2.8, 'MV':   3.5, 'LK':   1.5,
  'BN':   0.2, 'KH':   1.8, 'LA':   0.5, 'MM':   0.3, 'TL':   0.05,
  'KZ':   1.8, 'UZ':   0.8, 'AM':   0.8, 'IQ':   0.5, 'IR':   0.8,
  'NP':   0.5, 'MN':   0.4, 'BT':   0.1, 'KP':   0.0, 'YE':   0.05,
  // Ozeanien
  'FJ':   1.2, 'PG':   0.1, 'WS':   0.2, 'TO':   0.1, 'VU':   0.2,
  'SB':   0.05,'PW':   0.1, 'FM':   0.04,'MH':   0.03,
};

// ── Militärausgaben (Mrd. USD, SIPRI 2023) ───────────────────────────────────
const Map<String, double> militaerAusgaben = {
  // Top
  'US': 858.0, 'CN': 292.0, 'RU': 109.0, 'IN':  83.0, 'SA':  75.0,
  'GB':  68.0, 'DE':  66.0, 'FR':  61.0, 'KR':  50.0, 'JP':  48.0,
  'IT':  35.0, 'AU':  32.0, 'TW':  19.0, 'PL':  29.0, 'IL':  27.0,
  'CA':  26.0, 'TR':  25.0, 'NL':  23.0, 'AE':  22.0, 'BR':  20.0,
  'ES':  18.0, 'GR':  12.0, 'SE':  11.0, 'QA':  15.0, 'UA':  35.0,
  'EG':   9.0, 'MX':   8.0, 'FI':   7.0, 'BE':   7.0, 'DK':   6.0,
  'NO':  10.0, 'VN':   6.0, 'CH':   6.0, 'RO':   6.0, 'AT':   4.0,
  'NG':   4.0, 'HU':   4.0, 'PT':   4.0, 'CZ':   5.0, 'SK':   2.0,
  'PH':   4.0, 'KP':   4.0, 'PK':  10.0, 'AR':   5.0, 'MA':   5.5,
  'BD':   4.0, 'ZA':   3.0, 'MM':   3.0, 'TH':   8.0, 'ID':  10.0,
  'IQ':   7.0, 'KW':   8.0, 'MY':   4.5, 'IR':   6.8, 'OM':   5.5,
  'CL':   5.5, 'CO':  12.0, 'KE':   1.0, 'ET':   1.5, 'CD':   0.5,
  'IS':   0.1,
  // Europa (zusätzlich)
  'EE':   1.2, 'LV':   1.0, 'LT':   1.5, 'SI':   0.8, 'HR':   1.2,
  'BG':   1.8, 'RS':   1.0, 'BA':   0.3, 'ME':   0.1, 'MK':   0.2,
  'AL':   0.3, 'MD':   0.1, 'BY':   2.5, 'CY':   0.4, 'MT':   0.06,
  'LU':   0.5, 'IE':   1.2,
  // Nordamerika / Karibik
  'CU':   0.4, 'GT':   0.3, 'HN':   0.2, 'CR':   0.0, 'PA':   0.5,
  'DO':   0.4, 'JM':   0.1, 'TT':   0.1, 'BS':   0.08,
  // Südamerika
  'PE':   3.5, 'VE':   1.5, 'EC':   2.5, 'BO':   0.7, 'PY':   0.5,
  'UY':   1.0,
  // Afrika (zusätzlich)
  'TN':   1.2, 'LY':   0.5, 'SD':   1.8, 'SS':   0.4, 'AO':   1.2,
  'CM':   0.4, 'GH':   0.4, 'TZ':   0.5, 'UG':   0.8, 'RW':   0.4,
  'ZM':   0.2, 'ZW':   0.2, 'BW':   0.4, 'NA':   0.5, 'SN':   0.3,
  // Asien (zusätzlich)
  'BH':   1.8, 'YE':   0.5, 'JO':   3.2, 'LB':   2.8, 'SY':   1.5,
  'UZ':   1.5, 'KZ':   2.2, 'AZ':   2.8, 'GE':   0.8, 'AM':   0.7,
  'NP':   0.5, 'LK':   1.5, 'MN':   0.1, 'KH':   0.6,
  // Ozeanien
  'FJ':   0.08,'PG':   0.1, 'TO':   0.01,'SB':   0.01,
};

// ── Geburtenrate (Kinder pro Frau, World Bank 2023) ───────────────────────────
const Map<String, double> geburtenrate = {
  // Hohe Rate Afrika
  'NE': 6.8, 'ML': 5.9, 'TD': 5.7, 'SO': 5.7, 'CD': 5.6,
  'CF': 5.5, 'BF': 5.2, 'GN': 4.9, 'SS': 4.7, 'CM': 4.6,
  'UG': 4.6, 'AO': 4.5, 'MZ': 4.5, 'NG': 4.5, 'AF': 4.3,
  'ET': 4.2, 'SN': 4.2, 'MG': 4.0, 'SD': 4.0, 'TZ': 4.0,
  'GH': 3.8, 'KE': 3.4, 'PK': 3.3, 'PH': 2.7, 'EG': 2.9,
  'IL': 2.9, 'ZA': 2.4, 'SA': 2.4, 'AR': 2.2, 'ID': 2.2,
  'TR': 2.1, 'BD': 2.0, 'IN': 2.0, 'MX': 1.8, 'FR': 1.8,
  'AU': 1.6, 'US': 1.6, 'SE': 1.6, 'NZ': 1.6, 'IE': 1.7,
  'BR': 1.7, 'GB': 1.5, 'BE': 1.5, 'NL': 1.5, 'DE': 1.5,
  'HU': 1.5, 'PT': 1.4, 'AT': 1.4, 'CH': 1.4, 'RU': 1.4,
  'JP': 1.2, 'IT': 1.2, 'ES': 1.2, 'PL': 1.3, 'GR': 1.3,
  'CN': 1.1, 'KR': 0.7, 'TW': 0.9,
  // Europa (zusätzlich)
  'EE': 1.6, 'LV': 1.5, 'LT': 1.5, 'SI': 1.6, 'HR': 1.5,
  'BG': 1.5, 'RS': 1.5, 'BA': 1.3, 'ME': 1.7, 'MK': 1.5,
  'AL': 1.4, 'XK': 1.8, 'MD': 1.6, 'UA': 1.2, 'BY': 1.4,
  'CY': 1.3, 'MT': 1.1, 'RO': 1.7, 'SK': 1.5, 'CZ': 1.7,
  'IS': 1.7, 'LU': 1.4, 'DK': 1.7, 'FI': 1.3, 'NO': 1.4,
  // Nordamerika / Karibik
  'CU': 1.5, 'GT': 2.6, 'BZ': 2.4, 'HN': 2.4, 'SV': 1.9,
  'NI': 2.2, 'CR': 1.6, 'PA': 2.2, 'JM': 1.8, 'HT': 3.0,
  'DO': 2.2, 'TT': 1.7, 'BB': 1.6, 'BS': 1.8, 'LC': 1.6,
  'GD': 2.0, 'DM': 2.0, 'AG': 1.9, 'KN': 1.8, 'VC': 1.9,
  // Südamerika
  'CO': 1.7, 'PE': 2.2, 'VE': 2.2, 'EC': 2.1, 'BO': 2.6,
  'PY': 2.5, 'UY': 1.5, 'GY': 2.4, 'SR': 2.3, 'CL': 1.5,
  // Afrika (zusätzlich)
  'MA': 2.3, 'TN': 2.1, 'LY': 2.3, 'ZM': 4.3, 'ZW': 3.8,
  'RW': 3.8, 'BI': 5.2, 'ER': 3.8, 'DJ': 2.8, 'MW': 3.9,
  'BW': 2.8, 'NA': 3.2, 'LS': 3.0, 'SZ': 2.9, 'GA': 3.8,
  'CG': 4.5, 'MR': 4.5, 'GM': 4.8, 'GW': 4.4, 'SL': 4.2,
  'LR': 4.2, 'TG': 4.4, 'BJ': 5.0, 'CV': 2.2, 'SC': 2.2,
  'MU': 1.4,
  // Asien (zusätzlich)
  'KP': 1.8, 'BT': 1.8, 'MN': 2.8, 'NP': 2.0, 'LK': 2.2,
  'MV': 1.8, 'BN': 1.7, 'KH': 2.4, 'LA': 2.8, 'MM': 2.1,
  'TL': 3.8, 'MY': 1.8, 'KZ': 2.9, 'UZ': 2.8, 'TM': 2.5,
  'KG': 2.8, 'TJ': 3.1, 'AM': 1.6, 'GE': 2.1, 'AZ': 1.8,
  'IQ': 3.5, 'IR': 1.6, 'SY': 2.8, 'YE': 3.6, 'JO': 2.7,
  'LB': 2.1, 'KW': 2.1, 'QA': 1.8, 'BH': 1.9, 'OM': 2.6,
  'PS': 3.5,
  // Ozeanien
  'FJ': 2.6, 'PG': 3.8, 'WS': 3.5, 'TO': 3.2, 'VU': 3.8,
  'SB': 4.2, 'KI': 3.5, 'FM': 3.2, 'PW': 2.0, 'MH': 3.0,
  'NR': 3.0, 'TV': 3.0,
};

// ── Waldanteil (% der Landesfläche, Global Forest Watch 2023) ────────────────
const Map<String, double> waldanteil = {
  // Top Waldländer
  'SR': 93.0, 'GA': 90.0, 'GY': 84.0, 'SB': 78.0, 'PG': 74.0,
  'FM': 91.0, 'PW': 87.0, 'BT': 72.0, 'BN': 72.0, 'MH': 70.0,
  'FI': 73.0, 'JP': 68.0, 'SE': 68.0, 'TW': 60.0, 'WS': 60.0,
  'KR': 63.0, 'MY': 62.0, 'FJ': 56.0, 'EE': 56.0, 'SI': 62.0,
  'BR': 59.0, 'ME': 61.0, 'PE': 57.0, 'CO': 53.0, 'LV': 54.0,
  'VN': 42.0, 'MM': 45.0, 'BY': 42.0, 'BA': 43.0, 'TT': 44.0,
  'ID': 50.0, 'RU': 49.0, 'AT': 47.0, 'BS': 51.0, 'KH': 46.0,
  'KP': 46.0, 'DO': 41.0, 'CA': 38.0, 'HR': 40.0, 'NZ': 38.0,
  'LA': 58.0, 'SK': 40.0, 'MK': 39.0, 'BG': 36.0, 'LT': 35.0,
  'ES': 36.0, 'VU': 36.0, 'CD': 58.0, 'CG': 65.0, 'ZM': 65.0,
  'TL': 49.0, 'PT': 35.0, 'ZW': 45.0, 'HN': 41.0, 'TZ': 48.0,
  'MZ': 49.0, 'SL': 37.0, 'LR': 44.0, 'GM': 44.0, 'AO': 46.0,
  'US': 33.0, 'DE': 32.0, 'IT': 32.0, 'TH': 32.0, 'NO': 33.0,
  'PH': 29.0, 'CZ': 34.0, 'GT': 34.0, 'MX': 34.0, 'RS': 31.0,
  'FR': 31.0, 'GR': 31.0, 'CH': 31.0, 'XK': 45.0, 'TR': 28.0,
  'CU': 31.0, 'PY': 38.0, 'AL': 28.0, 'GN': 26.0, 'MG': 21.0,
  'CI': 33.0, 'CF': 36.0, 'IN': 24.0, 'NG': 25.0, 'GH': 34.0,
  'LU': 34.0, 'PL': 31.0, 'BE': 23.0, 'BZ': 61.0, 'PA': 62.0,
  'CN': 23.0, 'NP': 45.0, 'UA': 17.0, 'RW': 18.0, 'EC': 49.0,
  'MA': 13.0, 'GB': 13.0, 'BD': 17.0, 'LK': 33.0, 'CM': 42.0,
  'SO': 10.0, 'ER': 15.0, 'CY': 19.0, 'HU': 22.0, 'KG': 5.0,
  'IE': 11.0, 'NL': 11.0, 'ET': 15.0, 'DK': 14.0, 'CV': 21.0,
  'AU': 17.0, 'CL': 24.0, 'SD': 10.0, 'SN': 45.0, 'BO': 52.0,
  'ZA':  8.0, 'IL':  8.0, 'KE':  7.0, 'SA':  1.0, 'IS':  0.5,
  'AM': 11.0, 'AZ': 11.0, 'GE': 40.0, 'AF': 2.1, 'PK':  4.0,
  'IR':  7.0, 'IQ':  1.9, 'JO':  1.0, 'LB': 13.0, 'SY':  2.0,
  'EG':  0.1, 'GQ': 58.0, 'TD':  9.0, 'MR':  0.2, 'LS':  1.5,
  'GW': 26.0, 'BJ': 24.0, 'TG':  5.0, 'BF':  3.0, 'UG':  9.0,
  'MW': 33.0, 'BW': 11.0, 'NA':  8.0, 'SS': 30.0, 'BI':  6.0,
  'DJ':  0.2, 'KZ':  1.2, 'UZ':  8.0, 'TM':  8.8, 'TJ':  3.0,
  'MN':  9.0, 'MV':  3.0, 'KW':  0.3, 'QA':  0.0, 'BH':  0.5,
  'OM':  0.0, 'YE':  1.0, 'UY': 10.0, 'VE': 52.0, 'MT':  1.0,
  'RO': 29.0, 'MD': 12.0, 'TO': 12.0, 'KI': 15.0, 'TV': 33.0,
  'NR':  0.0,
};


// ── Alkoholkonsum (Liter reiner Alkohol pro Kopf/Jahr, WHO 2019, Bev. 15+) ───
const Map<String, double> alkoholkonsum = {
  // Europa
  'CZ':13.7, 'LT':12.9, 'LU':12.4, 'LV':12.5, 'RO':12.3, 'RU':11.7,
  'AT':11.8, 'BY':11.5, 'IE':11.5, 'GB':11.5, 'DE':12.4, 'LI':11.0,
  'MC':11.0, 'SM':11.0, 'BG':11.9, 'HU':10.8, 'SK':10.5, 'BE':10.5,
  'HR':10.4, 'EE':10.3, 'RS':10.0, 'SI':10.0, 'DK':10.0, 'AD':12.5,
  'PL':12.5, 'FR':11.4, 'FI': 9.4, 'SE': 8.8, 'UA': 8.6, 'PT':10.0,
  'CH': 9.9, 'BB': 9.9, 'US': 9.8, 'CY': 9.5, 'AR': 9.3, 'IT': 7.5,
  'ES':10.0, 'GR': 7.7, 'NO': 7.7, 'IS': 7.7, 'MD': 7.6, 'ME': 7.9,
  'MK': 4.0, 'MT': 7.2, 'AL': 4.9, 'XK': 4.0, 'BA': 6.8, 'TR': 1.7,
  // Amerika
  'CA':10.0, 'UY': 8.1, 'BR': 7.8, 'GY': 7.8, 'BS': 7.4, 'TT': 6.9,
  'SR': 6.9, 'CO': 6.2, 'PA': 6.2, 'DO': 6.0, 'PE': 6.7, 'VE': 6.3,
  'CU': 5.5, 'BZ': 5.5, 'MX': 5.2, 'NI': 5.0, 'CR': 5.1, 'HN': 4.3,
  'JM': 4.9, 'SV': 4.7, 'HT': 4.5, 'EC': 5.4, 'PY': 7.3, 'BO': 6.1,
  'GT': 3.7, 'CL': 7.6, 'DM': 7.1, 'GD': 5.2, 'LC': 6.3, 'VC': 5.8,
  'AG': 4.5, 'KN': 4.8,
  // Asien
  'KR':10.2, 'LA':10.4, 'JP': 8.5, 'TH': 8.3, 'VN': 8.7, 'GE': 8.3,
  'KZ': 7.7, 'PH': 6.6, 'KH': 7.3, 'MN': 7.5, 'IN': 5.9, 'CN': 7.2,
  'LK': 4.1, 'AM': 4.3, 'KG': 4.0, 'KP': 3.7, 'NP': 1.1, 'MM': 2.7,
  'TM': 2.9, 'SG': 2.0, 'BT': 1.8, 'TL': 1.4, 'UZ': 1.5,
  'MY': 0.9, 'ID': 0.9, 'MV': 0.8, 'TJ': 0.7, 'PK': 0.1, 'BN': 0.5,
  // Naher Osten
  'AE': 3.8, 'BH': 3.7, 'IL': 3.0, 'LB': 1.4, 'SY': 1.3, 'PS': 0.6,
  'JO': 0.7, 'QA': 0.7, 'OM': 0.7, 'YE': 0.5, 'IQ': 0.5,
  // Afrika
  'UG':12.0, 'NG':10.3, 'RW': 9.7, 'ZA': 9.5, 'NA': 9.5, 'BI': 9.3,
  'LS': 8.0, 'TZ': 8.7, 'GQ': 8.0, 'BF': 7.1, 'ET': 7.6, 'ZW': 7.3,
  'CM': 7.3, 'BW': 6.7, 'GA': 6.1, 'ZM': 6.8, 'AO': 5.9, 'SS': 5.2,
  'GW': 5.2, 'SL': 4.8, 'KE': 5.1, 'CV': 4.9, 'CF': 6.5, 'CG': 5.3,
  'MU': 4.0, 'CD': 3.9, 'SZ': 7.7, 'GH': 4.7, 'ST': 5.5, 'SC': 5.5,
  'GN': 2.6, 'MW': 2.8, 'MZ': 1.8, 'CI': 1.9, 'TG': 1.5, 'TN': 1.4,
  'LR': 5.5, 'KM': 1.3, 'ER': 1.0, 'ML': 0.6, 'MG': 0.7, 'MA': 0.7,
  'DJ': 0.7, 'GM': 0.8, 'SD': 0.3, 'SN': 0.3, 'EG': 0.3, 'MR': 0.2,
  'NE': 0.1, 'TD': 0.5, 'BJ': 1.5, 'DZ': 0.4,
  // Ozeanien
  'AU':10.6, 'NZ':10.2, 'PW': 7.7, 'FJ': 2.3, 'NR': 5.2, 'FM': 4.0,
  'MH': 3.9, 'TV': 2.5, 'WS': 1.8, 'TO': 1.7, 'SB': 1.5, 'PG': 1.3,
  'VU': 1.3, 'KI': 0.7,
};

// ── Olympia-Medaillen (Sommer-Olympiade, Gesamtmedaillen gesamt bis 2024) ────
const Map<String, double> olympiaMedaillen = {
  'US':2638, 'RU':1010, 'GB': 908, 'DE': 855, 'FR': 752, 'IT': 688,
  'CN': 636, 'AU': 559, 'SE': 497, 'HU': 494, 'JP': 439, 'NL': 427,
  'CA': 369, 'KR': 318, 'FI': 307, 'RO': 307, 'PL': 294, 'CZ': 237,
  'CU': 230, 'DK': 180, 'BR': 177, 'CH': 197, 'UA': 198, 'BE': 156,
  'ES': 155, 'NO': 148, 'GR': 125, 'NZ': 118, 'KE': 109,
  'TR': 101, 'AT':  95, 'ZA':  91, 'MX':  83, 'BY':  82, 'IR':  74,
  'AR':  73, 'ET':  66, 'KZ':  63, 'SK':  60, 'SI':  60, 'LT':  59,
  'HR':  56, 'UZ':  53, 'AZ':  50, 'IE':  46, 'IN':  41, 'ID':  42,
  'EG':  48, 'GE':  38, 'EE':  37, 'RS':  37, 'CO':  36, 'TT':  24,
  'AM':  24, 'LV':  27, 'MA':  27, 'TH':  28, 'KP':  54, 'IL':  18,
  'TN':  18, 'FJ':  18, 'TM':  14, 'CL':  13, 'CM':  12, 'PK':  11,
  'PE':  10, 'MY':  15, 'AE':   9, 'UG':   9, 'EC':   9, 'MD':   8,
  'BS':   8, 'GH':   8, 'KG':   8, 'SA':   7, 'TZ':   7, 'LU':   7,
  'HT':   6, 'BB':   6, 'VN':   4, 'RW':   4, 'LB':   4, 'BA':   4,
  'IQ':   3, 'JO':   3, 'QA':   3, 'ME':   3, 'LK':   2, 'TO':   2,
  'MN':   2, 'ZM':   2, 'PT':  69, 'DO':  15, 'PH':  16, 'TJ':   5,
  'SN':   5, 'DZ':  17, 'CI':   5, 'ZW':  17, 'NA':   4, 'NG':  25,
  'XK':   5, 'GY':   4, 'PA':   3, 'GT':   1, 'GD':   1, 'AG':   1,
  'BW':   1, 'AO':   1, 'CR':   1, 'LI':   2, 'LS':   1, 'CY':   1,
};

// ── Höchster Punkt (Meter über Meeresspiegel, Wikipedia) ──────────────────────
const Map<String, double> hoechsterPunkt = {
  // Europa
  'DE':2962, 'FR':4808, 'GB':1345, 'IT':4634, 'ES':3718, 'PT':2351,
  'NL': 322, 'BE': 694, 'CH':4634, 'AT':3798, 'SE':2104, 'NO':2469,
  'DK': 171, 'FI':1328, 'PL':2499, 'CZ':1602, 'HU':1014, 'GR':2917,
  'RO':2544, 'HR':1831, 'RS':2656, 'BG':2925, 'UA':2061, 'RU':5642,
  'TR':5137, 'AL':2764, 'AD':2942, 'BA':2386, 'BY': 346, 'CY':1952,
  'EE': 317, 'IE':1041, 'IS':2110, 'LI':2599, 'LT': 293, 'LU': 560,
  'LV': 311, 'MC': 163, 'MD': 430, 'ME':2522, 'MK':2764, 'MT': 253,
  'SI':2864, 'SK':2655, 'SM': 739, 'XK':2658,
  // Amerika
  'US':6190, 'CA':6194, 'MX':5636, 'BR':2994, 'AR':6962, 'CO':5775,
  'CL':6893, 'PE':6768, 'VE':5007, 'EC':6310, 'BO':6542, 'UY': 514,
  'PY': 842, 'GY':2810, 'SR':1280, 'CU':1974, 'DO':3175, 'HT':2680,
  'GT':4220, 'HN':2870, 'SV':2381, 'NI':2438, 'CR':3821, 'PA':3475,
  'BZ':1124, 'JM':2256, 'TT': 940, 'BB': 336, 'BS':  63, 'AG': 402,
  'DM':1447, 'GD': 840, 'KN':1156, 'LC': 950, 'VC':1234,
  // Asien
  'CN':8849, 'JP':3776, 'IN':8586, 'KR':1950, 'ID':4884, 'TH':2565,
  'VN':3143, 'PH':2954, 'MY':4095, 'SG': 166, 'PK':8611, 'BD':1052,
  'NP':8849, 'MM':3826, 'KZ':7010, 'UZ':4643, 'GE':5047, 'AM':4090,
  'AZ':4466, 'AF':7492, 'KG':7439, 'TJ':7495, 'TM':3139, 'MN':4374,
  'KP':2744, 'LA':2817, 'KH':1813, 'BT':7570, 'LK':2524, 'MV':   3,
  'TL':2963, 'BN':1850,
  // Naher Osten
  'SA':3133, 'AE':1934, 'IR':5671, 'IQ':3611, 'IL':1208, 'JO':1854,
  'LB':3088, 'QA': 103, 'KW': 306, 'OM':3074, 'YE':3666, 'BH': 122,
  'SY':2814, 'PS':1022,
  // Afrika
  'NG':2419, 'ET':4533, 'EG':2629, 'ZA':3451, 'KE':5199, 'GH': 883,
  'TZ':5895, 'MA':4165, 'DZ':3003, 'TN':1544, 'SN': 581, 'CM':4040,
  'CI':1752, 'MG':2876, 'AO':2620, 'BF': 749, 'BI':2685, 'BJ': 658,
  'BW':1491, 'CD':5109, 'CF':1420, 'CG': 903, 'CV':1394, 'DJ':2021,
  'ER':3013, 'GA':1020, 'GM':  53, 'GN':1752, 'GQ':3007, 'GW': 262,
  'KM':2360, 'LR':1440, 'LS':3482, 'LY':2267, 'ML':1155, 'MR': 915,
  'MU': 828, 'MW':3002, 'MZ':2436, 'NA':2606, 'NE':2022, 'RW':4519,
  'SC': 905, 'SD':3042, 'SL':1945, 'SO':2416, 'SS':3187, 'ST':2024,
  'SZ':1862, 'TD':3414, 'TG': 986, 'UG':5109, 'ZM':2301, 'ZW':2592,
  // Ozeanien
  'AU':2228, 'NZ':3724, 'PG':4509, 'FJ':1324, 'SB':2310, 'VU':1879,
  'WS':1858, 'TO':1033, 'FM': 791, 'PW': 242, 'MH':  10, 'KI':  81,
  'TV':   5, 'NR':  71,
};

// ── Jahresniederschlag (mm/Jahr, langjähriges Flächenmittel) ──────────────────
//
// QUELLE: Weltbank, Reihe AG.LND.PRCP.MM "Average precipitation in depth
// (mm per year)", Herkunft FAO (AQUASTAT). Das ist ein LANGJÄHRIGES Mittel
// über die Landesfläche, kein Messwert eines einzelnen Jahres — die Weltbank
// führt ihn nur unter dem Berichtsjahr 2022 (zwei Länder 2021). Abgerufen
// am 15.11.2026. 181 Länder kommen von dort.
//
// Drei Länder fehlen in der Weltbank-Reihe und sind aus nationalen bzw.
// klimatologischen Quellen ergänzt, jeweils ebenfalls ein Landesmittel:
//   RS Serbien      896  Wetterdienst RHMZ (hidmet.gov.rs), Normal 1961–1990
//   TW Taiwan      2502  Water Resources Agency, Mittel 1949–2009
//   ME Montenegro  1305  Weltbank Climate Knowledge Portal (CRU, 1901–2024),
//                        zitiert über tradingeconomics.com
//
// BEWUSST OHNE WERT (werden in dieser Kategorie nicht gezogen): Kosovo,
// Andorra, Liechtenstein, Monaco, San Marino, Vatikanstadt, Tonga,
// Mikronesien, Palau, Marshallinseln, Nauru, Kiribati und Tuvalu. Für Tuvalu
// (≈3400 mm, Funafuti) und Kiribati (≈2100 mm, Tarawa) gäbe es Zahlen — das
// sind aber Werte EINER Wetterstation, kein Landesmittel. Neben den
// Flächenmitteln aller anderen Länder wären sie methodisch nicht
// vergleichbar (bei Kiribati liegen zwischen Nord- und Südatollen über
// 1000 mm). Aufgenommen wird nur, was ein echtes Landesmittel ist.
//
// Spanne: Ägypten 18,1 bis Kolumbien 3240, Median rund 1030. Ägypten ist der
// einzige nicht ganzzahlige Wert der Quelle und bleibt so stehen.
const Map<String, double> jahresniederschlag = {
  'AE':78, 'AF':327, 'AG':1030, 'AL':1485, 'AM':562, 'AO':1010, 'AR':591,
  'AT':1110, 'AU':534, 'AZ':447, 'BA':1028, 'BB':1422, 'BD':2666, 'BE':847,
  'BF':748, 'BG':608, 'BH':83, 'BI':1274, 'BJ':1039, 'BN':2722, 'BO':1146,
  'BR':1761, 'BS':1292, 'BT':2200, 'BW':416, 'BY':618, 'BZ':1705, 'CA':537,
  'CD':1543, 'CF':1343, 'CG':1646, 'CH':1537, 'CI':1348, 'CL':1522, 'CM':1604,
  'CN':645, 'CO':3240, 'CR':2926, 'CU':1335, 'CV':228, 'CY':498, 'CZ':677,
  'DE':700, 'DJ':220, 'DK':703, 'DM':2083, 'DO':1410, 'DZ':89, 'EC':2274,
  'EE':626, 'EG':18.1, 'ER':384, 'ES':636, 'ET':848, 'FI':536, 'FJ':2592,
  'FR':867, 'GA':1831, 'GB':1220, 'GD':2350, 'GE':1026, 'GH':1187, 'GM':836,
  'GN':1651, 'GQ':2156, 'GR':652, 'GT':1996, 'GW':1577, 'GY':2387, 'HN':1976,
  'HR':1113, 'HT':1440, 'HU':589, 'ID':2702, 'IE':1118, 'IL':435, 'IN':1083,
  'IQ':216, 'IR':228, 'IS':1940, 'IT':832, 'JM':2051, 'JO':111, 'JP':1668,
  'KE':630, 'KG':533, 'KH':1904, 'KM':900, 'KN':1427, 'KP':1054, 'KR':1274,
  'KW':121, 'KZ':250, 'LA':1834, 'LB':661, 'LC':2301, 'LK':1712, 'LR':2391,
  'LS':788, 'LT':656, 'LU':934, 'LV':667, 'LY':56, 'MA':346, 'MD':450,
  'ME':1305, 'MG':1513, 'MK':619, 'ML':282, 'MM':2091, 'MN':241, 'MR':92,
  'MT':560, 'MU':2041, 'MV':1972, 'MW':1181, 'MX':758, 'MY':2875, 'MZ':1032,
  'NA':285, 'NE':151, 'NG':1150, 'NI':2280, 'NL':778, 'NO':1414, 'NP':1500,
  'NZ':1732, 'OM':125, 'PA':2928, 'PE':1738, 'PG':3142, 'PH':2348, 'PK':494,
  'PL':600, 'PS':402, 'PT':854, 'PY':1130, 'QA':74, 'RO':637, 'RS':896,
  'RU':460, 'RW':1212, 'SA':59, 'SB':3028, 'SC':2330, 'SD':250, 'SE':624,
  'SG':2497, 'SI':1162, 'SK':824, 'SL':2526, 'SN':686, 'SO':282, 'SR':2331,
  'SS':900, 'ST':3200, 'SV':1784, 'SY':252, 'SZ':788, 'TD':322, 'TG':1168,
  'TH':1622, 'TJ':691, 'TL':1500, 'TM':161, 'TN':207, 'TR':593, 'TT':2200,
  'TW':2502, 'TZ':1071, 'UA':565, 'UG':1180, 'US':715, 'UY':1300, 'UZ':206,
  'VC':1583, 'VE':2044, 'VN':1821, 'VU':2000, 'WS':2880, 'YE':167, 'ZA':495,
  'ZM':1020, 'ZW':657,
};

// ── Inflationsrate (%, Verbraucherpreise Jahresdurchschnitt 2023, IWF) ────────
//
// DERZEIT VON KEINEM SPIELMODUS GENUTZT. Die Kategorie "Inflationsrate" ist
// aus country_rankings.dart entfernt — in Higher/Lower und beim Schätzen war
// sie die undankbarste von allen: ein Jahreswert, der sich nicht aus dem Land
// ableiten lässt, bei dem schon das Vorzeichen wechselt und bei dem die
// Türkei-/Argentinien-Ausreißer jede Runde kippen.
//
// Der Datensatz bleibt stehen und nicht gelöscht: Er ist recherchiert, die
// Quelle ist dokumentiert, und er kostet nichts außer diesen Zeilen. Wer die
// Kategorie zurückholen will, braucht wieder einen Eintrag in
// rankingCategories und eine Skala in SkalaService (beides war
// `id: 'inflation'`, siehe Git-Verlauf).
const Map<String, double> inflationsrate = {
  // Europa
  'TR':53.9, 'HU':17.6, 'MD':13.5, 'UA':12.9, 'RS':12.1, 'PL':11.4,
  'CZ':10.7, 'EE':10.2, 'SK':10.5, 'RO':10.4, 'BG': 9.4, 'MK': 9.3,
  'LV': 9.0, 'HR': 8.4, 'IS': 8.7, 'LT': 8.7, 'SE': 8.5, 'ME': 8.5,
  'AT': 7.8, 'SI': 7.0, 'GB': 7.3, 'MT': 5.8, 'RU': 5.9, 'IT': 5.9,
  'DE': 5.9, 'IE': 5.2, 'PT': 5.3, 'NO': 5.5, 'BY': 5.0, 'FR': 5.7,
  'AL': 4.8, 'XK': 4.8, 'FI': 4.3, 'NL': 4.1, 'DK': 3.4, 'BA': 3.9,
  'GR': 3.5, 'ES': 3.5, 'LU': 3.0, 'CY': 3.1, 'CH': 2.1, 'BE': 2.3,
  // Amerika
  'VE':398.0, 'ZW':330.0, 'AR':133.5, 'SR': 65.0, 'HT': 40.0,
  'CO': 11.7, 'JM':  6.5, 'HN':  6.7, 'GT':  6.2, 'NI':  8.4,
  'CL':  7.6, 'PE':  6.3, 'TT':  4.4, 'BB':  4.0, 'MX':  5.5,
  'BR':  4.6, 'PY':  4.6, 'DO':  4.8, 'CR':  5.1, 'UY':  5.1,
  'BS':  3.2, 'GY':  2.5, 'BO':  2.6, 'EC':  2.2, 'PA':  1.5,
  'US':  4.1, 'CA':  3.9, 'SV':  4.1, 'BZ':  4.5, 'CU': 30.0,
  // Asien
  'LA': 31.2, 'PK': 28.9, 'KZ': 14.7, 'UZ': 11.4, 'KG': 10.8,
  'BD':  9.0, 'AZ':  8.8, 'MM':  8.8, 'NP':  7.7, 'TJ':  7.5,
  'TM':  8.0, 'MN': 10.4, 'LK': 16.5, 'TL':  8.3, 'BT':  4.8,
  'PH':  6.0, 'IN':  5.4, 'SG':  4.8, 'KH':  2.1, 'KR':  3.6,
  'ID':  3.8, 'JP':  3.3, 'VN':  3.3, 'GE':  2.5, 'AM':  2.5,
  'MY':  2.5, 'SA':  2.3, 'MV':  3.0, 'TH':  1.2, 'BN':  0.3,
  'CN':  0.2,
  // Naher Osten
  'LB':221.3, 'SY': 95.0, 'IR': 44.5, 'YE': 27.0, 'AE':  4.8,
  'IL':  4.2, 'IQ':  4.0, 'KW':  3.6, 'QA':  2.9, 'JO':  2.1,
  'OM':  1.0, 'BH':  1.0,
  // Afrika
  'SD': 63.3, 'SS': 45.1, 'SL': 43.6, 'GH': 38.1, 'ET': 28.2,
  'AF': 28.2, 'EG': 33.9, 'MW': 28.4, 'BI': 26.9, 'ZM': 13.0,
  'GM': 16.9, 'RW': 14.5, 'AO': 13.7, 'BW': 13.7, 'CD': 20.7,
  'ST': 18.2, 'GN': 11.7, 'VU': 10.8, 'MG':  9.9, 'TN':  9.3,
  'DZ':  9.3, 'KM':  8.0, 'MZ':  7.1, 'KE':  7.7, 'LS':  7.0,
  'LR': 10.5, 'MU':  6.9, 'MA':  6.1, 'CM':  6.4, 'ZA':  6.0,
  'NA':  6.0, 'SZ':  6.0, 'SC':  6.7, 'CG':  6.1, 'GQ':  5.0,
  'UG':  5.4, 'TG':  5.4, 'CV':  4.5, 'TZ':  4.0, 'CI':  4.4,
  'SN':  3.7, 'NE':  3.7, 'SO':  3.5, 'GA':  3.5, 'BJ':  2.7,
  'LY':  2.4, 'ML':  2.3, 'CF':  3.0, 'GW':  6.0, 'ER':  6.3,
  'NG': 24.5, 'DJ':  1.5, 'BF':  0.7, 'TD':  0.7,
  // Ozeanien
  'AU':  5.6, 'NZ':  5.7, 'SB':  5.7, 'TO':  5.7, 'WS':  8.7,
  'PG':  4.6, 'FJ':  3.4, 'FM':  3.0, 'MH':  3.0, 'KI':  2.5,
};

// ── Staatsschulden (% des BIP, Bruttoschuld Staat, IWF WEO 2023) ─────────────
//
// DERZEIT VON KEINEM SPIELMODUS GENUTZT. Die Kategorie "Staatsschulden" ist
// aus country_rankings.dart entfernt, damit aus Higher/Lower, dem großen
// Schätzen, dem Ranking und dem Lernpfad-Länder-Ranking.
//
// Der Datensatz bleibt aus demselben Grund stehen wie [inflationsrate]: Er
// ist recherchiert und die Quelle dokumentiert. Zurückholen hieße wieder ein
// Eintrag in rankingCategories, eine Skala in SkalaService und die
// Fakt-Texte im Schätzen (alles `id: 'debt'`, siehe Git-Verlauf).
const Map<String, double> staatsschulden = {
  // Europa
  'JP':261.3, 'GR':161.9, 'IT':137.3, 'PT': 99.1, 'BE':105.1, 'FR':109.9,
  'ES':107.7, 'GB':101.6, 'US':122.1, 'CA':106.4, 'SM': 79.5, 'AT': 74.7,
  'FI': 75.8, 'HU': 73.5, 'CY': 72.9, 'SI': 69.3, 'IS': 66.0, 'DE': 66.3,
  'ME': 65.1, 'HR': 63.8, 'SK': 57.2, 'RS': 52.0, 'MK': 52.5, 'MT': 49.9,
  'PL': 49.5, 'RO': 48.8, 'CZ': 44.0, 'IE': 43.7, 'LV': 40.8, 'LT': 38.0,
  'CH': 39.5, 'AL': 59.1, 'MD': 35.2, 'UA': 78.4, 'RU': 18.9, 'TR': 32.9,
  'SE': 32.7, 'NO': 38.2, 'NL': 46.3, 'DK': 29.3, 'BY': 29.4, 'BA': 27.5,
  'BG': 23.1, 'LU': 27.4, 'EE': 19.7,
  // Amerika
  'BB':134.0, 'BT':140.0, 'SR':104.0, 'LA':128.4, 'MX': 54.3, 'BR': 88.1, 'AR': 89.5, 'JM': 87.0, 'BZ': 90.0,
  'AG': 95.0, 'DO': 41.5, 'TT': 58.8, 'HN': 44.9, 'SV': 76.8, 'CR': 64.5,
  'PA': 54.9, 'CO': 60.4, 'PE': 32.8, 'EC': 58.0, 'BO': 75.7, 'UY': 61.0,
  'PY': 41.5, 'CL': 37.2, 'HT': 30.0, 'BS': 66.0, 'GT': 28.5, 'NI': 47.0,
  'GY': 25.0, 'LC': 66.0, 'GD': 64.0, 'KN': 48.0, 'VC': 73.0,
  // Asien
  'SG':170.4, 'MV':100.7, 'LK':115.7, 'IN': 81.9, 'CN': 83.6, 'PK': 80.9,
  'MY': 67.2, 'MN': 75.9, 'TJ': 78.3, 'KG': 58.5, 'PH': 60.3, 'TH': 61.4,
  'KR': 54.3, 'AM': 50.2, 'VN': 33.4, 'NP': 43.1, 'BD': 38.3, 'UZ': 39.7,
  'ID': 39.1, 'GE': 39.1, 'KZ': 23.3, 'TL': 17.3, 'AZ': 18.1, 'BN':  2.4,
  // Naher Osten
  'LB':280.0, 'BH':130.0, 'JO': 93.4, 'EG': 92.2, 'IL': 60.7, 'YE': 76.0,
  'IQ': 46.8, 'IR': 40.1, 'QA': 40.6, 'OM': 35.8, 'AE': 27.0, 'SA': 22.6,
  'KW':  3.6,
  // Afrika
  'ER':175.0, 'SD':196.0, 'CV':126.0, 'ZM':129.0, 'MZ': 96.9, 'ZW': 96.2,
  'GH': 84.9, 'AO': 84.9, 'MU': 81.2, 'TN': 80.2, 'GM': 80.5, 'RW': 68.0,
  'TG': 68.3, 'GA': 71.0, 'SN': 71.2, 'NA': 69.5, 'MA': 71.9, 'ZA': 73.8,
  'KE': 72.3, 'MW': 93.0, 'SL': 91.4, 'CG': 77.5, 'GW': 75.0, 'BI': 76.5,
  'GQ': 28.9, 'UG': 54.0, 'CM': 42.6, 'CI': 57.0, 'MG': 55.2, 'ET': 55.2,
  'BF': 57.9, 'BJ': 56.5, 'DZ': 56.2, 'CF': 51.4, 'NE': 50.7, 'ML': 50.6,
  'TD': 48.3, 'TZ': 44.2, 'DJ': 46.0, 'SS': 46.4, 'ST': 54.0, 'SZ': 45.0,
  'CD': 17.7, 'LY':  4.4, 'KM': 29.5, 'GN': 34.0, 'NG': 38.9, 'SC': 55.9,
  'LR': 59.5, 'LS': 61.5, 'BW': 19.6, 'SO':  6.5,
  // Ozeanien
  'AU': 49.0, 'NZ': 46.0, 'FJ': 82.0, 'PG': 48.0, 'SB': 40.0, 'VU': 28.0,
  'WS': 47.0, 'TO': 40.0, 'FM': 20.0, 'KI': 17.0,
};
