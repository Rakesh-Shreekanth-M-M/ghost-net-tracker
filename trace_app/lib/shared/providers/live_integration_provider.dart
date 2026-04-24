import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LiveDeviceModel {
  final String deviceId;
  final String name;
  final double latitude;
  final double longitude;
  final int batteryLevel;
  final String status;
  final int lastUpdated;

  LiveDeviceModel({
    required this.deviceId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.batteryLevel,
    required this.status,
    required this.lastUpdated,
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
    );
  }

  bool get isLive => (DateTime.now().millisecondsSinceEpoch - lastUpdated) < 60000; // < 60 seconds
}

final liveDevicesProvider = StreamProvider<List<LiveDeviceModel>>((ref) {
  final db = FirebaseDatabase.instance.ref('devices');
  return db.onValue.map((event) {
    if (!event.snapshot.exists) return [];
    final map = event.snapshot.value as Map<dynamic, dynamic>;
    return map.entries.map((e) {
      return LiveDeviceModel.fromJson(e.key.toString(), e.value as Map<dynamic, dynamic>);
    }).toList();
  });
});
