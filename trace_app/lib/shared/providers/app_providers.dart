import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../data/models/user_model.dart';
import '../../data/models/net_model.dart';
import '../../data/models/alert_model.dart';
import '../../data/models/device_location_model.dart';
import '../../data/models/geofence_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/nets_repository.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/repositories/alerts_repository.dart';
import '../../data/repositories/geofence_repository.dart';

// ─── Auth State ───────────────────────────────────────────────────────────
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final currentUserIdProvider = Provider<String?>((ref) {
  // Hackathon quick fix: Force demo user UID for all database streams
  return 'demo-user-123';
});

final userProfileProvider = FutureProvider.autoDispose<UserModel?>((ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return null;
  final repo = ref.read(authRepositoryProvider);
  return repo.getUserProfile(uid);
});

// ─── Nets ─────────────────────────────────────────────────────────────────
final netsStreamProvider = StreamProvider.autoDispose<List<NetModel>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value([]);
  return ref.read(netsRepositoryProvider).netsStream(uid);
});

final netDetailProvider =
    StreamProvider.autoDispose.family<NetModel?, String>((ref, netId) {
  return ref.read(netsRepositoryProvider).netStream(netId);
});

// ─── Locations ────────────────────────────────────────────────────────────
final deviceLocationProvider = StreamProvider.autoDispose
    .family<DeviceLocation?, String>((ref, deviceId) {
  return ref.read(locationRepositoryProvider).locationStream(deviceId);
});

// A combined provider that returns a map of deviceId -> DeviceLocation
final allLocationsProvider =
    StreamProvider.autoDispose<Map<String, DeviceLocation>>((ref) async* {
  final nets = ref.watch(netsStreamProvider).value ?? [];
  if (nets.isEmpty) {
    yield {};
    return;
  }

  // Combine location streams for each device
  final locationRepo = ref.read(locationRepositoryProvider);
  final Map<String, DeviceLocation> locations = {};

  for (final net in nets) {
    locationRepo.locationStream(net.deviceId).listen((loc) {
      if (loc != null) {
        locations[net.deviceId] = loc;
      }
    });
  }
  yield locations;
});

// ─── Alerts ───────────────────────────────────────────────────────────────
final alertsStreamProvider = StreamProvider.autoDispose<List<AlertModel>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value([]);
  return ref.read(alertsRepositoryProvider).alertsStream(uid);
});

final unacknowledgedCountProvider = Provider.autoDispose<int>((ref) {
  final alerts = ref.watch(alertsStreamProvider).value ?? [];
  return alerts.where((a) => !a.acknowledged).length;
});

// ─── Geofences ────────────────────────────────────────────────────────────
final geofencesStreamProvider =
    StreamProvider.autoDispose<List<GeofenceModel>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value([]);
  return ref.read(geofenceRepositoryProvider).geofencesStream(uid);
});

// ─── Selected Net (for dashboard bottom sheet) ────────────────────────────
final selectedNetIdProvider = StateProvider<String?>((ref) => null);

// ─── App Loading ──────────────────────────────────────────────────────────
final appInitializedProvider = StateProvider<bool>((ref) => false);

// ─── Live Integration Providers (For ESP32 testing) ───────────────────────
final liveAlertsProvider = StreamProvider.autoDispose<Map<String, dynamic>>((ref) {
  return FirebaseDatabase.instance.ref('alerts').orderByChild('timestamp').onValue.map((event) {
    if (!event.snapshot.exists) return {};
    return Map<String, dynamic>.from(event.snapshot.value as Map);
  });
});

