import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LiveDeviceModel {
  final String deviceId;
  final String name;
  final double latitude;
  final double longitude;
  final int batteryLevel;
  final String status;
  final int lastUpdated;
  final double ax;
  final double ay;
  final double az;
  final double jerkForce;
  final double accuracy;
  final double signal;
  final String signalLabel;
  final double signalPercent;
  final double ropeStrength;

  LiveDeviceModel({
    required this.deviceId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.batteryLevel,
    required this.status,
    required this.lastUpdated,
    this.ax = 0.0,
    this.ay = 0.0,
    this.az = 0.0,
    this.jerkForce = 0.0,
    this.accuracy     = 0.0,
    this.signal       = 0.85,
    this.signalLabel  = 'Strong',
    this.signalPercent = 85.0,
    this.ropeStrength = 0.0,
  });

  factory LiveDeviceModel.fromJson(String deviceId, Map<dynamic, dynamic> json) {
    return LiveDeviceModel(
      deviceId: deviceId,
      name: json['name'] as String? ?? deviceId,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      batteryLevel: (json['batteryLevel'] as num?)?.toInt() ?? 100,
      status: json['status'] as String? ?? 'active',
      lastUpdated: (json['lastUpdated'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      ax: (json['ax'] as num?)?.toDouble() ?? 0.0,
      ay: (json['ay'] as num?)?.toDouble() ?? 0.0,
      az: (json['az'] as num?)?.toDouble() ?? 0.0,
      jerkForce: (json['jerkForce'] as num?)?.toDouble() ?? 0.0,
      accuracy:      ((json['accuracy'] ?? 0) as num).toDouble(),
      ropeStrength:  ((json['jerkForce'] ?? json['ropeStrength'] ?? 0) as num).toDouble(),
      signal:        ((json['signal'] ?? 0.85) as num).toDouble(),
      signalPercent: (((json['signal'] ?? 0.85) as num) * 100).toDouble(),
      signalLabel:   _deriveSignalLabel(((json['signal'] ?? 0.85) as num).toDouble()),
    );
  }

  static String _deriveSignalLabel(double signal) {
    if (signal >= 0.7) return 'Strong';
    if (signal >= 0.4) return 'Moderate';
    return 'Weak';
  }

  bool get isLive {
    // If it's older than 60 seconds (60000 ms), it's offline
    return (DateTime.now().millisecondsSinceEpoch - lastUpdated) < 60000;
  }
}


final liveDevicesProvider = StreamProvider<List<LiveDeviceModel>>((ref) {
  final db = FirebaseFirestore.instance.collection('telemetry');
  return db.snapshots().map((snapshot) {
    if (snapshot.docs.isEmpty) return [];
    return snapshot.docs.map((doc) {
      final data = doc.data();
      // Handle the serverTimestamp properly in case it's a Timestamp object
      if (data['lastUpdated'] != null && data['lastUpdated'].runtimeType.toString() == 'Timestamp') {
        data['lastUpdated'] = (data['lastUpdated'] as Timestamp).toDate().millisecondsSinceEpoch;
      }
      return LiveDeviceModel.fromJson(doc.id, data);
    }).toList();
  });
});

final deviceAlertsProvider = StreamProvider.family<List<Map<String, dynamic>>, String>((ref, deviceId) {
  return FirebaseFirestore.instance
      .collection('alerts')
      .where('deviceId', isEqualTo: deviceId)
      .where('acknowledged', isEqualTo: false)
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});
