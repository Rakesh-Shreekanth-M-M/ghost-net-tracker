import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/device_location_model.dart';
import '../../data/repositories/location_repository.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  final String deviceId;
  final String netName;
  const HistoryScreen({super.key, required this.deviceId, required this.netName});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  GoogleMapController? _mapController;
  Duration _range = const Duration(hours: 24);
  List<DeviceLocation> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    final history = await ref
        .read(locationRepositoryProvider)
        .getLocationHistory(widget.deviceId, duration: _range);
    if (mounted) {
      setState(() {
        _history = history;
        _loading = false;
      });
      if (history.isNotEmpty) {
        _mapController?.animateCamera(
          CameraUpdate.newLatLng(LatLng(
            history.last.latitude,
            history.last.longitude,
          )),
        );
      }
    }
  }

  Set<Polyline> get _polylines {
    if (_history.length < 2) return {};
    return {
      Polyline(
        polylineId: const PolylineId('path'),
        points: _history
            .map((l) => LatLng(l.latitude, l.longitude))
            .toList(),
        color: AppTheme.primary,
        width: 4,
        patterns: [PatternItem.dash(20), PatternItem.gap(10)],
      ),
    };
  }

  Set<Marker> get _markers {
    if (_history.isEmpty) return {};
    final markers = <Marker>{};
    // Start marker
    markers.add(Marker(
      markerId: const MarkerId('start'),
      position: LatLng(_history.first.latitude, _history.first.longitude),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      infoWindow: InfoWindow(
        title: 'Start',
        snippet: DateFormat('HH:mm').format(_history.first.timestamp),
      ),
    ));
    // End marker
    markers.add(Marker(
      markerId: const MarkerId('end'),
      position: LatLng(_history.last.latitude, _history.last.longitude),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      infoWindow: InfoWindow(
        title: 'Latest',
        snippet: DateFormat('HH:mm').format(_history.last.timestamp),
      ),
    ));
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('${widget.netName} History'),
      ),
      body: Column(
        children: [
          // Range selector
          Container(
            color: AppTheme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Text('Range:',
                    style: TextStyle(
                        color: AppTheme.textMuted, fontSize: 13)),
                const SizedBox(width: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _RangeChip(
                          label: '24h',
                          selected: _range.inHours == 24,
                          onTap: () {
                            setState(() => _range = const Duration(hours: 24));
                            _loadHistory();
                          },
                        ),
                        _RangeChip(
                          label: '7 days',
                          selected: _range.inDays == 7,
                          onTap: () {
                            setState(() => _range = const Duration(days: 7));
                            _loadHistory();
                          },
                        ),
                        _RangeChip(
                          label: '30 days',
                          selected: _range.inDays == 30,
                          onTap: () {
                            setState(() => _range = const Duration(days: 30));
                            _loadHistory();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Map
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                GoogleMap(
                  onMapCreated: (ctrl) {
                    _mapController = ctrl;
                    ctrl.setMapStyle(AppConstants.darkMapStyle);
                  },
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(
                        AppConstants.defaultLat, AppConstants.defaultLng),
                    zoom: 11,
                  ),
                  polylines: _polylines,
                  markers: _markers,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                ),
                if (_loading)
                  Container(
                    color: AppTheme.background.withOpacity(0.8),
                    child: const Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  ),
              ],
            ),
          ),

          // Stats
          Container(
            color: AppTheme.surface,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _HistoryStat(
                  label: 'Points',
                  value: '${_history.length}',
                  icon: Icons.location_on_rounded,
                ),
                _HistoryStat(
                  label: 'Duration',
                  value: _history.length >= 2
                      ? _formatDuration(_history.last.timestamp
                          .difference(_history.first.timestamp))
                      : '—',
                  icon: Icons.access_time_rounded,
                ),
                _HistoryStat(
                  label: 'Avg Battery',
                  value: _history.isEmpty
                      ? '—'
                      : '${(_history.map((l) => l.batteryLevel).reduce((a, b) => a + b) / _history.length).toStringAsFixed(0)}%',
                  icon: Icons.battery_charging_full_rounded,
                ),
              ],
            ),
          ),

          // Timeline list
          Expanded(
            flex: 2,
            child: _history.isEmpty
                ? const Center(
                    child: Text('No location history for this period',
                        style: TextStyle(color: AppTheme.textMuted)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    itemCount: _history.length,
                    reverse: true,
                    itemBuilder: (_, i) {
                      final loc = _history[_history.length - 1 - i];
                      return _TimelineItem(loc: loc, isLatest: i == 0);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }
}

class _RangeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RangeChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryGlow : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppTheme.primary : AppTheme.border),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? AppTheme.primary : AppTheme.textMuted,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            )),
      ),
    );
  }
}

class _HistoryStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _HistoryStat(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primary, size: 18),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final DeviceLocation loc;
  final bool isLatest;
  const _TimelineItem({required this.loc, required this.isLatest});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Timeline dot + line
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: isLatest ? AppTheme.primary : AppTheme.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            Container(width: 2, height: 30, color: AppTheme.divider),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ),
                Text(
                  DateFormat('HH:mm').format(loc.timestamp),
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 11),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.battery_full_rounded,
                  color: loc.batteryLevel > 30
                      ? AppTheme.safe
                      : AppTheme.drifting,
                  size: 13,
                ),
                Text('${loc.batteryLevel}%',
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
