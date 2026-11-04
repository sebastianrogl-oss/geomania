import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Erzwungenes Update: Die Mindest-Buildnummer steht SERVERSEITIG.
///
/// ══ WARUM FIRESTORE UND NICHT REMOTE CONFIG ════════════════════════════════
///
/// Beides hätte funktioniert; Firestore gewinnt aus vier Gründen, die alle
/// daran hängen, dass es schon da ist:
///
///  1. KEINE NEUE ABHÄNGIGKEIT. `cloud_firestore` liegt im Projekt, ist
///     initialisiert und hat auf beiden Plattformen seine Einrichtung hinter
///     sich. `firebase_remote_config` wäre ein weiteres Paket samt
///     iOS-/Android-Konfiguration, zusätzlichem Startgewicht und einem
///     zweiten Ding, das bei einem Firebase-Upgrade brechen kann — für EINE
///     Zahl.
///  2. SOFORT WIRKSAM. Remote Config hat ein Mindest-Abrufintervall (ab Werk
///     12 Stunden) und trennt Holen von Aktivieren. Eine angehobene Schwelle
///     griffe dann irgendwann, nicht jetzt. Ein Firestore-Dokument ist beim
///     nächsten Start gelesen.
///  3. EINE MECHANIK FÜR BEIDES. Die gezielte Abzeichen-Verleihung
///     ([AbzeichenZuweisungService]) braucht ohnehin Firestore — pro uid, das
///     kann Remote Config gar nicht. Zwei Fernsteuerungen für zwei
///     benachbarte Aufgaben wären eine zu viel.
///  4. NACHSEHBAR. Was in der Firebase-Konsole in der Datenbank steht, ist
///     dasselbe, was die App liest. Bei Remote Config liegen zwischen
///     Eintrag und Wirkung Vorlagen, Bedingungen und Veröffentlichungsstände.
///
/// ══ WO DIE SCHWELLE STEHT ══════════════════════════════════════════════════
///
///     Sammlung:  app_konfiguration
///     Dokument:  update
///
///     {
///       "minBuildAndroid": 1,      // Zahl
///       "minBuildIos": 1,          // Zahl
///       "appStoreId": "",          // optional, nur iOS
///       "storeUrlAndroid": "",     // optional, überschreibt die Vorgabe
///       "storeUrlIos": ""          // optional, überschreibt die Vorgabe
///     }
///
/// Gesperrt wird, wenn die installierte Buildnummer KLEINER ist als die
/// Schwelle der jeweiligen Plattform. Die Vorgabe von 1 sperrt niemanden aus
/// — jeder je veröffentlichte Build liegt darüber.
///
/// ══ IM ZWEIFEL REINLASSEN ══════════════════════════════════════════════════
///
/// Jeder Fehlerfall endet bei `false`: kein Netz, Firestore nicht
/// erreichbar, Dokument fehlt, Feld fehlt, Feld ist keine Zahl, Zeitfenster
/// abgelaufen, Buildnummer nicht lesbar. Ein Serverproblem darf nie die ganze
/// Nutzerbasis aussperren — eine Sperre, die aus Versehen zuschlägt, lässt
/// sich nicht von aussen wieder öffnen, weil die App dann nicht mehr
/// benutzbar ist.
///
/// Das ist auch der Grund für [zeitfenster]: Die Prüfung sitzt im
/// Startablauf, und ein hängender Abruf wäre sonst ein hängender Start.
class UpdateZwangService {
  const UpdateZwangService._();

  static const sammlung = 'app_konfiguration';
  static const dokument = 'update';

  /// So lange darf der Abruf höchstens dauern. Danach: reinlassen.
  ///
  /// Drei Sekunden, weil der Start ohnehin auf eine Firestore-Abfrage wartet
  /// (AuthService.hatEigenenNamen im StartWrapper, am Gerät bis 1,2 s
  /// gemessen) — die beiden laufen nebeneinander, in der Regel kostet diese
  /// Prüfung also keine zusätzliche Wartezeit. Der Deckel greift nur, wenn
  /// die Verbindung steht, aber nichts liefert; ohne Verbindung scheitert der
  /// Abruf von sich aus schneller.
  static const zeitfenster = Duration(seconds: 3);

  /// Play Store über den Paketnamen — der ist immer korrekt und braucht
  /// nichts Eingetragenes.
  static String _playStore(String paket) =>
      'https://play.google.com/store/apps/details?id=$paket';

  /// App Store über die numerische ID aus dem Dokument.
  ///
  /// Ohne sie geht es nicht: Apple hat keine URL, die aus der Bundle-ID eine
  /// Produktseite macht. Ist `appStoreId` leer, bleibt die Suche — die landet
  /// bei der App, nur einen Tipp weiter. WER [minBuildIos] ANHEBT, TRÄGT
  /// DESHALB IM GLEICHEN ZUG `appStoreId` EIN.
  static String _appStore(String? id) =>
      (id == null || id.isEmpty)
          ? 'https://apps.apple.com/search?term=GeoMania'
          : 'https://apps.apple.com/app/id$id';

  /// Muss der Spieler aktualisieren, bevor er weiterspielen darf?
  ///
  /// Auf Web immer `false`: Dort gibt es keinen Store, auf den ein Knopf
  /// zeigen könnte, und die Browser-Fassung läuft ohnehin nur zum Prüfen.
  static Future<bool> mussAktualisieren() async {
    if (kIsWeb) return false;
    try {
      final info = await PackageInfo.fromPlatform();
      final build = int.tryParse(info.buildNumber);
      // Keine lesbare Buildnummer: dann ist nichts zu vergleichen.
      if (build == null) return false;

      final schwelle = (await _schwelle())?.fuerPlattform;
      if (schwelle == null) return false;

      final sperren = build < schwelle;
      debugPrint('[Update] Build $build, Schwelle $schwelle '
          '-> ${sperren ? 'gesperrt' : 'frei'}');
      return sperren;
    } catch (e) {
      debugPrint('[Update] Prüfung fehlgeschlagen, wird reingelassen: $e');
      return false;
    }
  }

  /// Öffnet den Store der jeweiligen Plattform.
  ///
  /// Liest das Dokument noch einmal, weil darin die Store-Adressen
  /// überschrieben werden können — und weil der Knopf erst nach der Sperre
  /// gedrückt wird, also nicht im Startablauf hängt. Scheitert das, bleibt
  /// die aus dem Paketnamen gebaute Vorgabe.
  static Future<bool> storeOeffnen() async {
    final url = await storeAdresse();
    if (url == null) return false;
    try {
      return await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[Update] Store nicht geöffnet: $e');
      return false;
    }
  }

  /// Die Store-Adresse dieser Plattform, oder null auf Web.
  static Future<String?> storeAdresse() async {
    if (kIsWeb) return null;
    final konfig = await _schwelle();
    if (Platform.isAndroid) {
      final eigen = konfig?.storeUrlAndroid;
      if (eigen != null && eigen.isNotEmpty) return eigen;
      final info = await PackageInfo.fromPlatform();
      return _playStore(info.packageName);
    }
    final eigen = konfig?.storeUrlIos;
    if (eigen != null && eigen.isNotEmpty) return eigen;
    return _appStore(konfig?.appStoreId);
  }

  static Future<_UpdateKonfig?> _schwelle() async {
    try {
      final schnappschuss = await FirebaseFirestore.instance
          .collection(sammlung)
          .doc(dokument)
          .get()
          .timeout(zeitfenster);
      final daten = schnappschuss.data();
      if (daten == null) return null;
      return _UpdateKonfig.aus(daten);
    } catch (e) {
      debugPrint('[Update] Schwelle nicht gelesen: $e');
      return null;
    }
  }
}

/// Das Dokument, in Felder zerlegt.
///
/// Jedes Feld einzeln abgesichert: Was in Firestore steht, hat niemand
/// typgeprüft eingetragen. Eine als Text eingetippte "31" ist der
/// wahrscheinlichste Tippfehler, deshalb wird sie mitgelesen — alles andere
/// zählt als nicht gesetzt und lässt rein.
class _UpdateKonfig {
  final int? minBuildAndroid;
  final int? minBuildIos;
  final String? appStoreId;
  final String? storeUrlAndroid;
  final String? storeUrlIos;

  const _UpdateKonfig({
    this.minBuildAndroid,
    this.minBuildIos,
    this.appStoreId,
    this.storeUrlAndroid,
    this.storeUrlIos,
  });

  static int? _zahl(Object? wert) => switch (wert) {
        final int i => i,
        final num n => n.toInt(),
        final String s => int.tryParse(s.trim()),
        _ => null,
      };

  static String? _text(Object? wert) => wert is String ? wert.trim() : null;

  factory _UpdateKonfig.aus(Map<String, dynamic> d) => _UpdateKonfig(
        minBuildAndroid: _zahl(d['minBuildAndroid']),
        minBuildIos: _zahl(d['minBuildIos']),
        appStoreId: _text(d['appStoreId']),
        storeUrlAndroid: _text(d['storeUrlAndroid']),
        storeUrlIos: _text(d['storeUrlIos']),
      );

  int? get fuerPlattform =>
      kIsWeb ? null : (Platform.isAndroid ? minBuildAndroid : minBuildIos);
}
