import 'package:equatable/equatable.dart';

class NetModel extends Equatable {
  final String netId;
  final String linkedUserId;
  final String deviceId;
  final String netName;
  final String status; // active | drifting | lost | recovered
  final DateTime createdAt;
  final DateTime lastUpdated;
  final String netType; // gillnet | trawl | other
  final String fisheryZone;
  final double? lastLat;
  final double? lastLng;
  final int? lastBattery;

  const NetModel({
    required this.netId,
    required this.linkedUserId,
    required this.deviceId,
    required this.netName,
    required this.status,
    required this.createdAt,
    required this.lastUpdated,
    required this.netType,
    required this.fisheryZone,
    this.lastLat,
    this.lastLng,
    this.lastBattery,
  });

  factory NetModel.fromJson(String id, Map<dynamic, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      if (val.runtimeType.toString() == 'Timestamp') return val.toDate(); // Cloud Firestore Timestamp
      return DateTime.now();
    }

    String getStatus(dynamic lastUpdatedVal) {
      if (lastUpdatedVal == null) return 'Active';
      final diff = DateTime.now().difference(parseDate(lastUpdatedVal));
      if (diff.inHours < 1) return 'Online';
      if (diff.inHours < 24) return 'Active';
      return 'Offline';
    }

    return NetModel(
      netId: id,
      linkedUserId: json['linkedUserId'] ?? json['userId'] ?? '',
      deviceId: json['deviceId'] ?? json['device_id'] ?? json['id'] ?? 'Unknown',
      netName: json['name'] ?? json['netName'] ?? json['net_name'] ?? 'Unnamed Net',
      status: json['status'] ?? getStatus(json['lastUpdated'] ?? json['createdAt']),
      createdAt: parseDate(json['createdAt']),
      lastUpdated: parseDate(json['lastUpdated'] ?? json['createdAt']),
      netType: json['type'] ?? json['netType'] ?? json['net_type'] ?? (json['metadata'] as Map?)?['type'] ?? 'Other',
      fisheryZone: json['fisheryZone'] ?? (json['metadata'] as Map?)?['location'] ?? '',
      lastLat: (json['lastLat'] as num?)?.toDouble(),
      lastLng: (json['lastLng'] as num?)?.toDouble(),
      lastBattery: json['lastBattery'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'linkedUserId': linkedUserId,
      'deviceId': deviceId,
      'netName': netName,
      'status': status,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'lastUpdated': lastUpdated.millisecondsSinceEpoch,
      'metadata': {
        'type': netType,
        'location': fisheryZone,
      },
      'lastLat': lastLat,
      'lastLng': lastLng,
      'lastBattery': lastBattery,
    };
  }

  NetModel copyWith({
    String? status,
    DateTime? lastUpdated,
    double? lastLat,
    double? lastLng,
    int? lastBattery,
  }) {
    return NetModel(
      netId: netId,
      linkedUserId: linkedUserId,
      deviceId: deviceId,
      netName: netName,
      status: status ?? this.status,
      createdAt: createdAt,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      netType: netType,
      fisheryZone: fisheryZone,
      lastLat: lastLat ?? this.lastLat,
      lastLng: lastLng ?? this.lastLng,
      lastBattery: lastBattery ?? this.lastBattery,
    );
  }

  @override
  List<Object?> get props => [netId, status, lastUpdated];
}
