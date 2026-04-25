import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/net_model.dart';

class NetsRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DatabaseReference _rtdb = FirebaseDatabase.instance.ref();
  final _uuid = const Uuid();

  // ─── Get All Nets for User ─────────────────────────────────────────
  Stream<List<NetModel>> netsStream(String userId) {
    return _firestore
        .collection('nets')
        .where('linkedUserId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) => NetModel.fromJson(doc.id, doc.data())).toList();
      list.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
      return list;
    });
  }

  // ─── Get Single Net ───────────────────────────────────────────────
  Future<NetModel?> getNet(String netId) async {
    final doc = await _firestore.collection('nets').doc(netId).get();
    if (!doc.exists || doc.data() == null) return null;
    return NetModel.fromJson(doc.id, doc.data()!);
  }

  Stream<NetModel?> netStream(String netId) {
    return _firestore.collection('nets').doc(netId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return NetModel.fromJson(doc.id, doc.data()!);
    });
  }

  // ─── Add Net ──────────────────────────────────────────────────────
  Future<void> addNet({
    required String name,
    required String deviceId,
    required String netType,
    String? fisheryZone,
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Not authenticated');

      await FirebaseFirestore.instance.collection('nets').add({
        'name':         name,
        'deviceId':     deviceId,
        'type':         netType,
        'fisheryZone':  fisheryZone ?? '',
        'linkedUserId': uid,
        'createdAt':    FieldValue.serverTimestamp(),
        'lastStatus':   'PENDING',
        'lastSeen':     null,
      });
    } catch (e) {
      // Re-throw so the UI can catch it and show error
      rethrow;
    }
  }

  // ─── Update Net ───────────────────────────────────────────────────
  Future<void> updateNetStatus(String netId, String status) async {
    await _firestore.collection('nets').doc(netId).update({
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
    await _firestore.collection('nets').doc(netId).update({
      'lastLat': lat,
      'lastLng': lng,
      'lastBattery': battery,
      'lastUpdated': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // ─── Delete Net ───────────────────────────────────────────────────
  Future<void> deleteNet(String netId, String userId, String deviceId) async {
    await _firestore.collection('nets').doc(netId).delete();
  }
}

final netsRepositoryProvider = Provider<NetsRepository>((ref) {
  return NetsRepository();
});
