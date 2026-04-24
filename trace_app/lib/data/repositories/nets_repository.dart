import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/net_model.dart';

class NetsRepository {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final _uuid = const Uuid();

  // ─── Get All Nets for User ─────────────────────────────────────────
  Stream<List<NetModel>> netsStream(String userId) {
    return _db
        .child('nets')
        .orderByChild('userId')
        .equalTo(userId)
        .onValue
        .map((event) {
      if (!event.snapshot.exists) return [];
      final map = event.snapshot.value as Map<dynamic, dynamic>;
      return map.entries.map((e) {
        return NetModel.fromJson(e.key.toString(), e.value as Map<dynamic, dynamic>);
      }).toList()
        ..sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
    });
  }

  // ─── Get Single Net ───────────────────────────────────────────────
  Future<NetModel?> getNet(String netId) async {
    final snap = await _db.child('nets/$netId').get();
    if (!snap.exists) return null;
    return NetModel.fromJson(netId, snap.value as Map<dynamic, dynamic>);
  }

  Stream<NetModel?> netStream(String netId) {
    return _db.child('nets/$netId').onValue.map((event) {
      if (!event.snapshot.exists) return null;
      return NetModel.fromJson(
          netId, event.snapshot.value as Map<dynamic, dynamic>);
    });
  }

  // ─── Add Net ──────────────────────────────────────────────────────
  Future<NetModel> addNet({
    required String userId,
    required String deviceId,
    required String netName,
    required String netType,
    required String fisheryZone,
  }) async {
    final netId = _uuid.v4();
    final net = NetModel(
      netId: netId,
      userId: userId,
      deviceId: deviceId,
      netName: netName,
      status: 'active',
      createdAt: DateTime.now(),
      lastUpdated: DateTime.now(),
      netType: netType,
      fisheryZone: fisheryZone,
    );
    await _db.child('nets/$netId').set(net.toJson());
    // Also register device under user
    await _db.child('users/$userId/devices/$deviceId').set(true);
    return net;
  }

  // ─── Update Net ───────────────────────────────────────────────────
  Future<void> updateNetStatus(String netId, String status) async {
    await _db.child('nets/$netId').update({
      'status': status,
      'lastUpdated': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> updateNetLocation(
    String netId, {
    required double lat,
    required double lng,
    required int battery,
  }) async {
    await _db.child('nets/$netId').update({
      'lastLat': lat,
      'lastLng': lng,
      'lastBattery': battery,
      'lastUpdated': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // ─── Delete Net ───────────────────────────────────────────────────
  Future<void> deleteNet(String netId, String userId, String deviceId) async {
    await _db.child('nets/$netId').remove();
    await _db.child('users/$userId/devices/$deviceId').remove();
    await _db.child('device_locations/$deviceId').remove();
  }
}

final netsRepositoryProvider = Provider<NetsRepository>((ref) {
  return NetsRepository();
});
