import 'package:equatable/equatable.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class GeofenceModel extends Equatable {
  final String geofenceId;
  final String userId;
  final String netId;
  final String name;
  final String type; // safe_zone | danger_zone
  final List<LatLng> coordinates;
  final bool alertsEnabled;
  final DateTime createdAt;
  final String? netName;

  const GeofenceModel({
    required this.geofenceId,
    required this.userId,
    required this.netId,
    required this.name,
    required this.type,
    required this.coordinates,
    required this.alertsEnabled,
    required this.createdAt,
    this.netName,
  });

  factory GeofenceModel.fromJson(String id, Map<dynamic, dynamic> json) {
    final coordsList = (json['coordinates'] as List<dynamic>? ?? []);
    final coords = coordsList.map((c) {
      final coord = c as Map<dynamic, dynamic>;
      return LatLng(
        (coord['lat'] as num).toDouble(),
        (coord['lng'] as num).toDouble(),
      );
    }).toList();

    return GeofenceModel(
      geofenceId: id,
      userId: json['userId'] ?? '',
      netId: json['netId'] ?? '',
      name: json['name'] ?? 'Unnamed Zone',
      type: json['type'] ?? 'safe_zone',
      coordinates: coords,
      alertsEnabled: json['alerts'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['createdAt'])
          : DateTime.now(),
      netName: json['netName'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'netId': netId,
      'name': name,
      'type': type,
      'coordinates': coordinates
          .map((c) => {'lat': c.latitude, 'lng': c.longitude})
          .toList(),
      'alerts': alertsEnabled,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'netName': netName,
    };
  }

  /// Returns true if the given point is inside this geofence polygon
  bool containsPoint(LatLng point) {
    if (coordinates.length < 3) return false;
    int intersections = 0;
    for (int i = 0; i < coordinates.length; i++) {
      final a = coordinates[i];
      final b = coordinates[(i + 1) % coordinates.length];
      if (((a.longitude <= point.longitude && point.longitude < b.longitude) ||
              (b.longitude <= point.longitude &&
                  point.longitude < a.longitude)) &&
          (point.latitude <
              (b.latitude - a.latitude) /
                      (b.longitude - a.longitude) *
                      (point.longitude - a.longitude) +
                  a.latitude)) {
        intersections++;
      }
    }
    return intersections % 2 != 0;
  }

  @override
  List<Object?> get props => [geofenceId, alertsEnabled];
}
