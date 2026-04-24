import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/alert_model.dart';

class AlertsRepository {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final _uuid = const Uuid();

  // ─── Stream all alerts for a user ─────────────────────────────────
  Stream<List<AlertModel>> alertsStream(String userId) {
    return _db
        .child('alerts')
        .orderByChild('userId')
        .equalTo(userId)
        .onValue
        .map((event) {
      if (!event.snapshot.exists) return [];
      final map = event.snapshot.value as Map<dynamic, dynamic>;
      return map.entries.map((e) {
        return AlertModel.fromJson(
            e.key.toString(), e.value as Map<dynamic, dynamic>);
      }).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    });
  }

  // ─── Unacknowledged alert count ───────────────────────────────────
  Stream<int> unacknowledgedCountStream(String userId) {
    return alertsStream(userId).map(
      (alerts) => alerts.where((a) => !a.acknowledged).length,
    );
  }

  // ─── Create alert ─────────────────────────────────────────────────
  Future<AlertModel> createAlert({
    required String netId,
    required String deviceId,
    required String userId,
    required String type,
    required String severity,
    required String message,
    String? netName,
  }) async {
    final alertId = _uuid.v4();
    final alert = AlertModel(
      alertId: alertId,
      netId: netId,
      deviceId: deviceId,
      type: type,
      severity: severity,
      message: message,
      timestamp: DateTime.now(),
      acknowledged: false,
      userId: userId,
      netName: netName,
    );
    await _db.child('alerts/$alertId').set(alert.toJson());
    return alert;
  }

  // ─── Acknowledge alert ────────────────────────────────────────────
  Future<void> acknowledgeAlert(String alertId) async {
    await _db.child('alerts/$alertId/acknowledged').set(true);
  }

  // ─── Delete old alerts (cleanup) ──────────────────────────────────
  Future<void> deleteAlert(String alertId) async {
    await _db.child('alerts/$alertId').remove();
  }
}

final alertsRepositoryProvider = Provider<AlertsRepository>((ref) {
  return AlertsRepository();
});
