import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/geofence_model.dart';
import '../../data/models/net_model.dart';
import '../../data/repositories/geofence_repository.dart';
import '../../shared/providers/app_providers.dart';

class GeofenceScreen extends ConsumerStatefulWidget {
  const GeofenceScreen({super.key});

  @override
  ConsumerState<GeofenceScreen> createState() => _GeofenceScreenState();
}

class _GeofenceScreenState extends ConsumerState<GeofenceScreen>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  final List<LatLng> _drawingPoints = [];
  bool _isDrawing = false;
  String _geofenceType = 'safe_zone';
  String? _selectedNetId;
  String? _selectedNetName;
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final geofencesAsync = ref.watch(geofencesStreamProvider);
    final netsAsync = ref.watch(netsStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Geofences'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(text: 'My Zones'),
            Tab(text: 'Draw Zone'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // ── Tab 1: List ──────────────────────────────────────────
          geofencesAsync.when(
            data: (gfs) => gfs.isEmpty
                ? _buildEmptyList()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: gfs.length,
                    itemBuilder: (_, i) => _GeofenceCard(
                      geofence: gfs[i],
                      onToggle: (enabled) => ref
                          .read(geofenceRepositoryProvider)
                          .toggleAlerts(gfs[i].geofenceId, enabled),
                      onDelete: () => ref
                          .read(geofenceRepositoryProvider)
                          .deleteGeofence(gfs[i].geofenceId),
                    ),
                  ),
            loading: () =>
                const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
            error: (e, _) => Center(child: Text('$e')),
          ),

          // ── Tab 2: Draw Map ──────────────────────────────────────
          _buildDrawTab(netsAsync.value ?? []),
        ],
      ),
    );
  }

  Widget _buildDrawTab(List<NetModel> nets) {
    final color = _geofenceType == 'safe_zone'
        ? AppTheme.safe
        : AppTheme.lost;

    return Stack(
      children: [
        GoogleMap(
          onMapCreated: (ctrl) {
            _mapController = ctrl;
            ctrl.setMapStyle(AppConstants.darkMapStyle);
          },
          initialCameraPosition: const CameraPosition(
            target: LatLng(AppConstants.defaultLat, AppConstants.defaultLng),
            zoom: 11,
          ),
          polygons: _drawingPoints.length >= 3
              ? {
                  Polygon(
                    polygonId: const PolygonId('drawing'),
                    points: _drawingPoints,
                    fillColor: color.withOpacity(0.2),
                    strokeColor: color,
                    strokeWidth: 2,
                  )
                }
              : {},
          markers: _drawingPoints
              .map((p) => Marker(
                    markerId: MarkerId('${p.latitude},${p.longitude}'),
                    position: p,
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      _geofenceType == 'safe_zone'
                          ? BitmapDescriptor.hueGreen
                          : BitmapDescriptor.hueRed,
                    ),
                  ))
              .toSet(),
          onTap: _isDrawing
              ? (pt) => setState(() => _drawingPoints.add(pt))
              : null,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        ),
        // Controls panel at bottom
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildDrawControls(nets, color),
        ),
        // Drawing indicator
        if (_isDrawing)
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Tap map to add polygon points (${_drawingPoints.length} pts)',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDrawControls(List<NetModel> nets, Color color) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Type toggle
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      setState(() => _geofenceType = 'safe_zone'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _geofenceType == 'safe_zone'
                          ? AppTheme.safe.withOpacity(0.2)
                          : AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _geofenceType == 'safe_zone'
                            ? AppTheme.safe
                            : AppTheme.border,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shield_outlined,
                            color: _geofenceType == 'safe_zone'
                                ? AppTheme.safe
                                : AppTheme.textMuted,
                            size: 16),
                        const SizedBox(width: 6),
                        Text('Safe Zone',
                            style: TextStyle(
                              color: _geofenceType == 'safe_zone'
                                  ? AppTheme.safe
                                  : AppTheme.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      setState(() => _geofenceType = 'danger_zone'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _geofenceType == 'danger_zone'
                          ? AppTheme.lost.withOpacity(0.2)
                          : AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _geofenceType == 'danger_zone'
                            ? AppTheme.lost
                            : AppTheme.border,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: _geofenceType == 'danger_zone'
                                ? AppTheme.lost
                                : AppTheme.textMuted,
                            size: 16),
                        const SizedBox(width: 6),
                        Text('Danger Zone',
                            style: TextStyle(
                              color: _geofenceType == 'danger_zone'
                                  ? AppTheme.lost
                                  : AppTheme.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Net selector
          if (nets.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: _selectedNetId,
              decoration: const InputDecoration(
                labelText: 'Assign to Net',
                prefixIcon: Icon(Icons.set_meal_rounded,
                    color: AppTheme.textMuted, size: 18),
              ),
              dropdownColor: AppTheme.surfaceCard,
              items: nets
                  .map((n) => DropdownMenuItem(
                        value: n.netId,
                        child: Text(n.netName),
                      ))
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _selectedNetId = v;
                  _selectedNetName =
                      nets.firstWhere((n) => n.netId == v).netName;
                });
              },
            ),
          const SizedBox(height: 12),
          // Action buttons
          Row(
            children: [
              if (_isDrawing && _drawingPoints.isNotEmpty)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _drawingPoints.removeLast()),
                    icon: const Icon(Icons.undo_rounded, size: 16),
                    label: const Text('Undo'),
                  ),
                ),
              if (_isDrawing && _drawingPoints.isNotEmpty)
                const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isDrawing ? _saveGeofence : _startDrawing,
                  icon: Icon(
                      _isDrawing
                          ? Icons.save_rounded
                          : Icons.edit_location_alt_rounded,
                      size: 16),
                  label: Text(_isDrawing ? 'Save Zone' : 'Start Drawing'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              if (_isDrawing) ...[
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _isDrawing = false;
                    _drawingPoints.clear();
                  }),
                  child: const Text('Cancel'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _startDrawing() {
    setState(() {
      _isDrawing = true;
      _drawingPoints.clear();
    });
  }

  Future<void> _saveGeofence() async {
    if (_drawingPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Add at least 3 points to create a zone'),
        backgroundColor: AppTheme.drifting,
      ));
      return;
    }
    if (_selectedNetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Select a net to assign this zone to'),
        backgroundColor: AppTheme.drifting,
      ));
      return;
    }

    final uid = ref.read(currentUserIdProvider) ?? '';
    await ref.read(geofenceRepositoryProvider).createGeofence(
          userId: uid,
          netId: _selectedNetId!,
          name: '${_selectedNetName ?? "Net"} ${_geofenceType == "safe_zone" ? "Safe" : "Danger"} Zone',
          type: _geofenceType,
          coordinates: List.from(_drawingPoints),
          alertsEnabled: true,
          netName: _selectedNetName,
        );

    if (mounted) {
      setState(() {
        _isDrawing = false;
        _drawingPoints.clear();
      });
      _tabCtrl.animateTo(0);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Geofence created successfully!'),
      ));
    }
  }

  Widget _buildEmptyList() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.pentagon_outlined,
              color: AppTheme.textMuted, size: 60),
          const SizedBox(height: 16),
          const Text('No Zones Yet',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Draw safe or danger zones on the map\nto receive alerts when nets cross them',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _tabCtrl.animateTo(1),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Draw a Zone'),
          ),
        ],
      ),
    );
  }
}

class _GeofenceCard extends StatelessWidget {
  final GeofenceModel geofence;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;
  const _GeofenceCard(
      {required this.geofence,
      required this.onToggle,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isSafe = geofence.type == 'safe_zone';
    final color = isSafe ? AppTheme.safe : AppTheme.lost;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isSafe ? Icons.shield_outlined : Icons.warning_amber_rounded,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(geofence.name,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    '${geofence.netName ?? "Unknown Net"} · ${geofence.coordinates.length} pts',
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isSafe ? 'SAFE ZONE' : 'DANGER ZONE',
                      style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Switch(
                  value: geofence.alertsEnabled,
                  onChanged: onToggle,
                  activeThumbColor: AppTheme.primary,
                ),
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.lost, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
