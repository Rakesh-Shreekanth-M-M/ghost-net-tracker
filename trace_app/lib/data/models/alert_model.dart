import 'package:equatable/equatable.dart';

class AlertModel extends Equatable {
  final String alertId;
  final String netId;
  final String deviceId;
  final String type;
  final String severity;
  final String message;
  final DateTime timestamp;
  final bool acknowledged;
  final String userId;
  final String? netName;

  const AlertModel({
    required this.alertId,
    required this.netId,
    required this.deviceId,
    required this.type,
    required this.severity,
    required this.message,
    required this.timestamp,
    required this.acknowledged,
    required this.userId,
    this.netName,
  });

  factory AlertModel.fromJson(String id, Map<dynamic, dynamic> json) {
    return AlertModel(
      alertId: id,
      netId: json['netId'] ?? '',
      deviceId: json['deviceId'] ?? '',
      type: json['type'] ?? 'device_offline',
      severity: json['severity'] ?? 'low',
      message: json['message'] ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'])
          : DateTime.now(),
      acknowledged: json['acknowledged'] as bool? ?? false,
      userId: json['userId'] ?? '',
      netName: json['netName'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'netId': netId,
      'deviceId': deviceId,
      'type': type,
      'severity': severity,
      'message': message,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'acknowledged': acknowledged,
      'userId': userId,
      'netName': netName,
    };
  }

  AlertModel copyWith({bool? acknowledged}) {
    return AlertModel(
      alertId: alertId,
      netId: netId,
      deviceId: deviceId,
      type: type,
      severity: severity,
      message: message,
      timestamp: timestamp,
      acknowledged: acknowledged ?? this.acknowledged,
      userId: userId,
      netName: netName,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'geofence_breach':
        return 'Geofence Breach';
      case 'battery_low':
        return 'Battery Low';
      case 'device_offline':
        return 'Device Offline';
      case 'rope_break':
        return 'Rope Break Detected';
      default:
        return 'Alert';
    }
  }

  String get typeIcon {
    switch (type) {
      case 'geofence_breach':
        return '🚨';
      case 'battery_low':
        return '🔋';
      case 'device_offline':
        return '📡';
      case 'rope_break':
        return '⚠️';
      default:
        return '🔔';
    }
  }

  @override
  List<Object?> get props => [alertId, acknowledged];
}
