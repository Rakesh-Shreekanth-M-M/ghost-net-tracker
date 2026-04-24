import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/geofence_model.dart';

class GeofenceRepository {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final _uuid = const Uuid();

  Stream<List<GeofenceModel>> geofencesStream(String userId) {
    return _db
        .child('geofences')
        .orderByChild('userId')
        .equalTo(userId)
        .onValue
        .map((event) {
      if (!event.snapshot.exists) return [];
      final map = event.snapshot.value as Map<dynamic, dynamic>;
      return map.entries.map((e) {
        return GeofenceModel.fromJson(
            e.key.toString(), e.value as Map<dynamic, dynamic>);
      }).toList();
    });
  }

  Future<GeofenceModel> createGeofence({
    required String userId,
    required String netId,
    required String name,
    required String type,
    required List<LatLng> coordinates,
    required bool alertsEnabled,
    String? netName,
  }) async {
    final gfId = _uuid.v4();
    final gf = GeofenceModel(
      geofenceId: gfId,
      userId: userId,
      netId: netId,
      name: name,
      type: type,
      coordinates: coordinates,
      alertsEnabled: alertsEnabled,
      createdAt: DateTime.now(),
      netName: netName,
    );
    await _db.child('geofences/$gfId').set(gf.toJson());
    return gf;
  }

  Future<void> toggleAlerts(String geofenceId, bool enabled) async {
    await _db.child('geofences/$geofenceId/alerts').set(enabled);
  }

  Future<void> deleteGeofence(String geofenceId) async {
    await _db.child('geofences/$geofenceId').remove();
  }

  // ─── Check if a point is outside all safe geofences ──────────────
  /// Returns the breached geofence if point is outside a safe_zone,
  /// or inside a danger_zone.
  GeofenceModel? checkBreach(
      List<GeofenceModel> geofences, LatLng point, String netId) {
    for (final gf in geofences.where((g) => g.netId == netId && g.alertsEnabled)) {
      if (gf.type == 'safe_zone' && !gf.containsPoint(point)) {
        return gf;
      }
      if (gf.type == 'danger_zone' && gf.containsPoint(point)) {
        return gf;
      }
    }
    return null;
  }
}

final geofenceRepositoryProvider = Provider<GeofenceRepository>((ref) {
  return GeofenceRepository();
});
