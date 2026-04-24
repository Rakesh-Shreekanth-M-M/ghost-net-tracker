import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/device_location_model.dart';

class LocationRepository {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // ─── Real-time location stream for a device ────────────────────────
  Stream<DeviceLocation?> locationStream(String deviceId) {
    return _db
        .child('device_locations/$deviceId')
        .onValue
        .map((event) {
      if (!event.snapshot.exists) return null;
      return DeviceLocation.fromJson(
          deviceId, event.snapshot.value as Map<dynamic, dynamic>);
    });
  }

  // ─── Get latest location (one-shot) ──────────────────────────────
  Future<DeviceLocation?> getLatestLocation(String deviceId) async {
    final snap = await _db.child('device_locations/$deviceId').get();
    if (!snap.exists) return null;
    return DeviceLocation.fromJson(
        deviceId, snap.value as Map<dynamic, dynamic>);
  }

  // ─── Post location (used by ESP32 / simulator) ─────────────────────
  Future<void> postLocation(DeviceLocation location) async {
    await _db
        .child('device_locations/${location.deviceId}')
        .set(location.toJson());

    // Append to history
    final histRef = _db
        .child('location_history/${location.deviceId}')
        .push();
    await histRef.set(location.toJson());
  }

  // ─── Location history ─────────────────────────────────────────────
  Future<List<DeviceLocation>> getLocationHistory(
    String deviceId, {
    Duration duration = const Duration(hours: 24),
  }) async {
    final since = DateTime.now().subtract(duration).millisecondsSinceEpoch;
    final snap = await _db
        .child('location_history/$deviceId')
        .orderByChild('timestamp')
        .startAt(since)
        .get();

    if (!snap.exists) return [];
    final map = snap.value as Map<dynamic, dynamic>;
    return map.entries.map((e) {
      return DeviceLocation.fromJson(
          deviceId, e.value as Map<dynamic, dynamic>);
    }).toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }
}

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepository();
});
