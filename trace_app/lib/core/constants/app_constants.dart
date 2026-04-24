class AppConstants {
  // ─── Firebase / Backend ───────────────────────────────────────────
  // TODO: Replace with your actual backend URL once deployed
  static const String backendBaseUrl = 'http://localhost:3000';
  static const String wsUrl = 'ws://localhost:3000/live';

  // ─── Google Maps ──────────────────────────────────────────────────
  // TODO: Replace with your actual Google Maps API key
  static const String googleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  // ─── Map Style (Dark Ocean) ───────────────────────────────────────
  static const String darkMapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#0a0f1e"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#7fa8c9"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#040911"}]},
    {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#1e3a52"}]},
    {"featureType":"administrative.country","elementType":"labels.text.fill","stylers":[{"color":"#5a8fa8"}]},
    {"featureType":"landscape","elementType":"geometry","stylers":[{"color":"#0d1b2a"}]},
    {"featureType":"poi","stylers":[{"visibility":"off"}]},
    {"featureType":"road","stylers":[{"visibility":"off"}]},
    {"featureType":"transit","stylers":[{"visibility":"off"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#041020"}]},
    {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#1a4a6b"}]}
  ]''';

  // ─── Timing ───────────────────────────────────────────────────────
  static const int locationUpdateIntervalSec = 30;
  static const int sosUpdateIntervalSec = 5;
  static const int offlineThresholdMinutes = 120; // 2 hours → mark lost

  // ─── Net Status ───────────────────────────────────────────────────
  static const String statusActive = 'active';
  static const String statusLost = 'lost';
  static const String statusDrifting = 'drifting';
  static const String statusRecovered = 'recovered';
  static const String statusOffline = 'offline';

  // ─── Alert Types ──────────────────────────────────────────────────
  static const String alertGeofenceBreach = 'geofence_breach';
  static const String alertBatteryLow = 'battery_low';
  static const String alertDeviceOffline = 'device_offline';
  static const String alertRopeBreak = 'rope_break';

  // ─── Battery Thresholds ───────────────────────────────────────────
  static const int batteryLowThreshold = 20;
  static const int batteryCriticalThreshold = 10;

  // ─── Default Map Settings ─────────────────────────────────────────
  static const double defaultLat = 13.0827; // Chennai (fishing coast)
  static const double defaultLng = 80.2707;
  static const double defaultZoom = 10.0;

  // ─── Hive Box Names ───────────────────────────────────────────────
  static const String hiveBoxUser = 'user_box';
  static const String hiveBoxNets = 'nets_box';
  static const String hiveBoxSettings = 'settings_box';

  // ─── SharedPrefs Keys ─────────────────────────────────────────────
  static const String prefUserId = 'user_id';
  static const String prefUserEmail = 'user_email';
  static const String prefUserName = 'user_name';
  static const String prefUserRole = 'user_role';
  static const String prefFcmToken = 'fcm_token';
  static const String prefNotificationsEnabled = 'notifications_enabled';
  static const String prefSmsEnabled = 'sms_enabled';
}

// ─── Enums ────────────────────────────────────────────────────────────────
enum NetStatus { active, drifting, lost, recovered, offline }

enum AlertSeverity { low, medium, high }

enum AlertType { geofenceBreach, batteryLow, deviceOffline, ropeBreak }

enum NetType { gillnet, trawl, other }

enum UserRole { fisherman, authority, ngo }

enum GeofenceType { safeZone, dangerZone }

// ─── Extensions ───────────────────────────────────────────────────────────
extension NetStatusExt on NetStatus {
  String get label {
    switch (this) {
      case NetStatus.active:
        return 'Safe';
      case NetStatus.drifting:
        return 'Drifting';
      case NetStatus.lost:
        return 'Lost';
      case NetStatus.recovered:
        return 'Recovered';
      case NetStatus.offline:
        return 'Offline';
    }
  }

  String get value {
    return name;
  }

  static NetStatus fromString(String s) {
    return NetStatus.values.firstWhere(
      (e) => e.name == s.toLowerCase(),
      orElse: () => NetStatus.offline,
    );
  }
}

extension UserRoleExt on UserRole {
  String get label {
    switch (this) {
      case UserRole.fisherman:
        return 'Fisherman';
      case UserRole.authority:
        return 'Authority';
      case UserRole.ngo:
        return 'NGO';
    }
  }
}
