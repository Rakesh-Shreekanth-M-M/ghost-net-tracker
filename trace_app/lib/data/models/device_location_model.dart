import 'package:equatable/equatable.dart';

class DeviceLocation extends Equatable {
  final String deviceId;
  final double latitude;
  final double longitude;
  final double altitude;
  final double accuracy;
  final DateTime timestamp;
  final int batteryLevel;
  final int signal; // RSSI
  final bool waterDetected;
  final double ropeStrength; // 0–100

  const DeviceLocation({
    required this.deviceId,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.accuracy,
    required this.timestamp,
    required this.batteryLevel,
    required this.signal,
    required this.waterDetected,
    required this.ropeStrength,
  });

  factory DeviceLocation.fromJson(String deviceId, Map<dynamic, dynamic> json) {
    return DeviceLocation(
      deviceId: deviceId,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      altitude: (json['altitude'] as num?)?.toDouble() ?? 0.0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      timestamp: json['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'])
          : DateTime.now(),
      batteryLevel: json['batteryLevel'] as int? ?? 100,
      signal: json['signal'] as int? ?? -70,
      waterDetected: json['waterDetected'] as bool? ?? false,
      ropeStrength: (json['ropeStrength'] as num?)?.toDouble() ?? 100.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'accuracy': accuracy,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'batteryLevel': batteryLevel,
      'signal': signal,
      'waterDetected': waterDetected,
      'ropeStrength': ropeStrength,
    };
  }

  // Signal quality label
  String get signalLabel {
    if (signal >= -60) return 'Excellent';
    if (signal >= -70) return 'Good';
    if (signal >= -80) return 'Fair';
    return 'Weak';
  }

  int get signalPercent {
    // Normalize RSSI (-30 = 100%, -100 = 0%)
    final val = ((signal + 100) / 70 * 100).clamp(0, 100).toInt();
    return val;
  }

  @override
  List<Object?> get props => [deviceId, latitude, longitude, timestamp];
}
