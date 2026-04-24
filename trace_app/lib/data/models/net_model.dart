import 'package:equatable/equatable.dart';

class NetModel extends Equatable {
  final String netId;
  final String userId;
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
    required this.userId,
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
    return NetModel(
      netId: id,
      userId: json['userId'] ?? '',
      deviceId: json['deviceId'] ?? '',
      netName: json['netName'] ?? 'Unnamed Net',
      status: json['status'] ?? 'offline',
      createdAt: json['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['createdAt'])
          : DateTime.now(),
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['lastUpdated'])
          : DateTime.now(),
      netType: (json['metadata'] as Map?)?['type'] ?? 'other',
      fisheryZone: (json['metadata'] as Map?)?['location'] ?? '',
      lastLat: (json['lastLat'] as num?)?.toDouble(),
      lastLng: (json['lastLng'] as num?)?.toDouble(),
      lastBattery: json['lastBattery'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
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
      userId: userId,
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
