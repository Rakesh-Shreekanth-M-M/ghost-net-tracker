import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/device_location_model.dart';
import '../../shared/providers/app_providers.dart';

class NavigationScreen extends ConsumerStatefulWidget {
  final String netId;
  const NavigationScreen({super.key, required this.netId});

  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  bool _sosMode = false;
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final netAsync = ref.watch(netDetailProvider(widget.netId));

    return netAsync.when(
      data: (net) {
        if (net == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Navigate')),
            body: const Center(child: Text('Net not found')),
          );
        }

        final locAsync = ref.watch(deviceLocationProvider(net.deviceId));
        final loc = locAsync.value;

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Text('Navigate to ${net.netName}'),
            actions: [
              // SOS toggle
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, child) {
                  return Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _sosMode
                          ? AppTheme.lost
                              .withOpacity(0.3 + _pulseCtrl.value * 0.3)
                          : AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _sosMode ? AppTheme.lost : AppTheme.border,
                      ),
                    ),
                    child: GestureDetector(
                      onTap: () => setState(() => _sosMode = !_sosMode),
                      child: Row(
                        children: [
                          const Icon(Icons.sos_rounded, size: 14),
                          const SizedBox(width: 4),
                          Text('SOS',
                              style: TextStyle(
                                color: _sosMode
                                    ? AppTheme.lost
                                    : AppTheme.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Map
              Expanded(
                flex: 3,
                child: Stack(
                  children: [
                    GoogleMap(
                      onMapCreated: (ctrl) {
                        _mapController = ctrl;
                        ctrl.setMapStyle(AppConstants.darkMapStyle);
                        if (loc != null) {
                          ctrl.animateCamera(CameraUpdate.newLatLng(
                            LatLng(loc.latitude, loc.longitude),
                          ));
                        }
                      },
                      initialCameraPosition: CameraPosition(
                        target: loc != null
                            ? LatLng(loc.latitude, loc.longitude)
                            : const LatLng(AppConstants.defaultLat,
                                AppConstants.defaultLng),
                        zoom: 13,
                      ),
                      markers: loc != null
                          ? {
                              Marker(
                                markerId: const MarkerId('net'),
                                position:
                                    LatLng(loc.latitude, loc.longitude),
                                icon:
                                    BitmapDescriptor.defaultMarkerWithHue(
                                  BitmapDescriptor.hueAzure,
                                ),
                                infoWindow: InfoWindow(
                                  title: net.netName,
                                  snippet:
                                      'Bat: ${loc.batteryLevel}%',
                                ),
                              )
                            }
                          : {},
                      myLocationEnabled: true,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                    ),
                    if (_sosMode)
                      Positioned(
                        top: 12,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, __) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppTheme.lost.withOpacity(
                                    0.7 + _pulseCtrl.value * 0.3),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.warning_rounded,
                                      color: Colors.white, size: 16),
                                  SizedBox(width: 6),
                                  Text('SOS MODE — 5s update active',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Navigation panel
              Container(
                color: AppTheme.surface,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    if (loc != null) ...[
                      // Distance + bearing
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _NavStat(
                            icon: Icons.near_me_rounded,
                            label: 'Distance',
                            value: _formatDistance(0.0), // placeholder
                          ),
                          _NavStat(
                            icon: Icons.battery_full_rounded,
                            label: 'Battery',
                            value: '${loc.batteryLevel}%',
                          ),
                          _NavStat(
                            icon: Icons.signal_cellular_alt_rounded,
                            label: 'Signal',
                            value: loc.signalLabel,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Coordinates
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGlow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.glassBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_rounded,
                                color: AppTheme.primary, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              '${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}',
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // Navigate button
                    ElevatedButton.icon(
                      onPressed: loc != null
                          ? () => _launchNavigation(loc)
                          : null,
                      icon: const Icon(Icons.navigation_rounded),
                      label: const Text('Open Navigation'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Center map button
                    OutlinedButton.icon(
                      onPressed: loc != null
                          ? () => _mapController?.animateCamera(
                                CameraUpdate.newLatLng(
                                    LatLng(loc.latitude, loc.longitude)),
                              )
                          : null,
                      icon: const Icon(Icons.center_focus_strong_rounded),
                      label: const Text('Center on Net'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.primary)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('$e')),
      ),
    );
  }

  Future<void> _launchNavigation(DeviceLocation loc) async {
    final url = Uri.parse(
        'google.navigation:q=${loc.latitude},${loc.longitude}&mode=d');
    final fallback = Uri.parse(
        'https://maps.google.com/?daddr=${loc.latitude},${loc.longitude}');
    if (!await launchUrl(url)) {
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.toStringAsFixed(0)} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
}

class _NavStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _NavStat(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 16)),
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted, fontSize: 11)),
      ],
    );
  }
}
