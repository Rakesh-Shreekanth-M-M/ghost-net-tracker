import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

import '../../shared/providers/app_providers.dart';
import '../../shared/providers/live_integration_provider.dart';
import '../../shared/widgets/net_status_chip.dart';
import '../../shared/widgets/battery_bar.dart';

// ─── Main Screen ──────────────────────────────────────────────────────────
class HomeMapScreen extends ConsumerStatefulWidget {
  const HomeMapScreen({super.key});

  @override
  ConsumerState<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends ConsumerState<HomeMapScreen>
    with TickerProviderStateMixin {
  LiveDeviceModel? _selectedNet;
  bool _bottomSheetVisible = false;

  late AnimationController _sheetAnim;
  late Animation<Offset> _sheetSlide;

  // Main pulse ticker for all three dots
  late AnimationController _pulse1;
  late AnimationController _pulse2;
  late AnimationController _pulse3;

  // Zoom state
  double _zoomLevel = 1.0;
  static const double _zoomMin = 0.5;
  static const double _zoomMax = 3.0;
  static const double _zoomStep = 0.2;

  // Smooth zoom animation
  late AnimationController _zoomAnim;
  late Animation<double> _zoomTransition;
  double _zoomFrom = 1.0;
  double _zoomTo = 1.0;

  // Scan-line / grid drift animation
  late AnimationController _gridAnim;

  @override
  void initState() {
    super.initState();

    _sheetAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _sheetSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _sheetAnim, curve: Curves.easeOutCubic));

    // Each marker gets a slightly different pulse speed
    _pulse1 = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat();
    _pulse2 = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat();
    _pulse3 = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();

    _zoomAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _zoomTransition =
        CurvedAnimation(parent: _zoomAnim, curve: Curves.easeOutCubic);
    _zoomAnim.addListener(() {
      setState(() {
        _zoomLevel = _zoomFrom + (_zoomTo - _zoomFrom) * _zoomTransition.value;
      });
    });

    _gridAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _sheetAnim.dispose();
    _pulse1.dispose();
    _pulse2.dispose();
    _pulse3.dispose();
    _gridAnim.dispose();
    _zoomAnim.dispose();
    super.dispose();
  }

  void _selectDevice(LiveDeviceModel device) {
    setState(() {
      _selectedNet = device;
      _bottomSheetVisible = true;
    });
    _sheetAnim.forward();
  }

  void _dismissSheet() {
    _sheetAnim.reverse().then((_) {
      if (mounted) {
        setState(() {
          _bottomSheetVisible = false;
          _selectedNet = null;
        });
      }
    });
  }

  AnimationController _pulseForIndex(int i) {
    switch (i % 3) {
      case 0:
        return _pulse1;
      case 1:
        return _pulse2;
      default:
        return _pulse3;
    }
  }

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(liveDevicesProvider);
    final devices = devicesAsync.value ?? [];

    return Scaffold(
      body: Stack(
        children: [
          // ── Animated Placeholder Map (with zoom) ─────────────────
          GestureDetector(
            onTap: () => _dismissSheet(),
            child: ClipRect(
              child: AnimatedBuilder(
                animation: Listenable.merge([_gridAnim, _zoomAnim]),
                builder: (_, __) => Transform.scale(
                  scale: _zoomLevel,
                  child: CustomPaint(
                    painter: _OceanMapPainter(
                      devices: devices,
                      gridProgress: _gridAnim.value,
                      // pass inverse zoom so painter keeps markers same screen size
                      markerScale: 1.0 / _zoomLevel,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),

          // ── Net Marker Dots ───────────────────────────────────────
          ..._buildMarkerDots(),

          // ── Top Header Bar ────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopBar(devices),
          ),

          // ── FAB Buttons ───────────────────────────────────────────
          Positioned(
            right: 16,
            bottom: _bottomSheetVisible ? 300 : 100,
            child: _buildFabs(),
          ),

          // ── Device List (bottom) ─────────────────────────────────
          if (!_bottomSheetVisible)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildDeviceList(devices),
            ),

          // ── Selected Net Sheet ────────────────────────────────────
          if (_bottomSheetVisible)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: _sheetSlide,
                child: _selectedNet != null
                    ? _buildDeviceBottomSheet(_selectedNet!)
                    : const SizedBox(),
              ),
            ),

          // ── Empty hint ────────────────────────────────────────────
          devicesAsync.when(
            data: (nets) => nets.isEmpty ? _buildEmptyHint() : const SizedBox(),
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }

  // ─── Marker dots ──────────────────────────────────────────────────────
  List<Widget> _buildMarkerDots() {
    return [];
  }

  // ─── Top bar ──────────────────────────────────────────────────────────
  Widget _buildTopBar(List<LiveDeviceModel> nets) {
    final alertCount = nets.where((n) => n.status == 'lost').length;
    final activeCount = nets.where((n) => n.status == 'active').length;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.background.withOpacity(0.98),
            AppTheme.background.withOpacity(0.0),
          ],
          stops: const [0.6, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Row(
            children: [
              // Logo
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFF00D9FF), Color(0xFF004D6D)],
                  ),
                  boxShadow: AppTheme.primaryShadow,
                ),
                child: const Icon(Icons.waves_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TRACE',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                      )),
                  Text(
                    nets.isNotEmpty
                        ? '${nets.length} nets tracked'
                        : '3 demo nets tracked',
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 11),
                  ),
                ],
              ),
              const Spacer(),
              // Live indicator
              const Row(
                children: [
                  _PulsingDot(color: AppTheme.safe),
                  SizedBox(width: 6),
                  Text('LIVE',
                      style: TextStyle(
                        color: AppTheme.safe,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      )),
                ],
              ),
              const SizedBox(width: 12),
              if (activeCount > 0)
                _StatusBadge(
                    count: activeCount,
                    color: AppTheme.safe,
                    icon: Icons.check_circle_outline),
              const SizedBox(width: 8),
              if (alertCount > 0)
                _StatusBadge(
                    count: alertCount,
                    color: AppTheme.lost,
                    icon: Icons.warning_amber_rounded),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Zoom helpers ──────────────────────────────────────────────────────
  void _animateZoomTo(double target) {
    _zoomFrom = _zoomLevel;
    _zoomTo = target.clamp(_zoomMin, _zoomMax);
    _zoomAnim.forward(from: 0);
  }

  void _zoomIn() => _animateZoomTo(_zoomLevel + _zoomStep);
  void _zoomOut() => _animateZoomTo(_zoomLevel - _zoomStep);

  void _locateMe() {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
              ),
            ),
            SizedBox(width: 12),
            Text('Locating nearest net...'),
          ],
        ),
        duration: Duration(seconds: 2),
        backgroundColor: AppTheme.surfaceCard,
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.location_on_rounded, color: AppTheme.safe, size: 18),
              SizedBox(width: 10),
              Text('Net #001 is 2.3 km away'),
            ],
          ),
          duration: Duration(seconds: 3),
          backgroundColor: AppTheme.surfaceCard,
        ),
      );
    });
  }

  // ─── FABs ─────────────────────────────────────────────────────────────
  Widget _buildFabs() {
    final canZoomIn = _zoomLevel < _zoomMax - 0.01;
    final canZoomOut = _zoomLevel > _zoomMin + 0.01;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Zoom controls group ──────────────────────────────────
        Container(
          width: 48,
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Zoom in
              InkWell(
                key: const Key('zoom_in_fab'),
                onTap: canZoomIn ? _zoomIn : null,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
                child: SizedBox(
                  width: 48,
                  height: 40,
                  child: Icon(
                    Icons.add_rounded,
                    color: canZoomIn ? AppTheme.primary : AppTheme.textMuted,
                    size: 20,
                  ),
                ),
              ),
              // Zoom level readout
              Container(
                height: 1,
                color: AppTheme.border,
              ),
              Container(
                height: 28,
                alignment: Alignment.center,
                child: Text(
                  '${_zoomLevel.toStringAsFixed(1)}x',
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                height: 1,
                color: AppTheme.border,
              ),
              // Zoom out
              InkWell(
                key: const Key('zoom_out_fab'),
                onTap: canZoomOut ? _zoomOut : null,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(14)),
                child: SizedBox(
                  width: 48,
                  height: 40,
                  child: Icon(
                    Icons.remove_rounded,
                    color: canZoomOut ? AppTheme.primary : AppTheme.textMuted,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // ── Other FABs ───────────────────────────────────────────
        _MapFab(
          id: 'add_net_fab',
          icon: Icons.add_location_alt_rounded,
          onTap: () => context.push('/nets/add'),
          color: AppTheme.primary,
          tooltip: 'Add net',
        ),
        const SizedBox(height: 10),
        _MapFab(
          id: 'geofence_fab',
          icon: Icons.pentagon_outlined,
          onTap: () => context.push('/geofences'),
          color: AppTheme.drifting,
          tooltip: 'Geofences',
        ),
        const SizedBox(height: 10),
        _MapFab(
          id: 'my_location_fab',
          icon: Icons.my_location_rounded,
          onTap: _locateMe,
          color: AppTheme.primary,
          tooltip: 'Locate nearest net',
        ),
      ],
    );
  }

  // ─── Demo net list strip ───────────────────────────────────────────────
  Widget _buildDeviceList(List<LiveDeviceModel> devices) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            AppTheme.background.withOpacity(0.98),
            AppTheme.background.withOpacity(0.0),
          ],
          stops: const [0.55, 1.0],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                Icon(Icons.radar_rounded, color: AppTheme.primary, size: 14),
                SizedBox(width: 6),
                Text('ACTIVE TRACKING',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    )),
              ],
            ),
          ),
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: devices.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final device = devices[i];
                final isLive = device.isLive;
                final color = !isLive
                    ? Colors.grey
                    : AppTheme.netStatusColor(device.status);
                final ctrl = _pulseForIndex(i);
                return GestureDetector(
                  onTap: () => _selectDevice(device),
                  child: Container(
                    width: 180,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: color.withOpacity(0.35), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.12),
                          blurRadius: 18,
                        ),
                        ...AppTheme.cardShadow,
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            if (isLive)
                              AnimatedBuilder(
                                animation: ctrl,
                                builder: (_, __) => Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: color,
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withOpacity(
                                            0.5 * (1 - ctrl.value)),
                                        blurRadius: 8 + 8 * ctrl.value,
                                        spreadRadius: 2 * ctrl.value,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.grey,
                                ),
                              ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(device.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  )),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${device.latitude.toStringAsFixed(4)}°N  ${device.longitude.toStringAsFixed(4)}°E',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 10,
                                )),
                            const SizedBox(height: 6),
                            _StatusPill(
                                status: isLive ? device.status : 'offline',
                                color: color),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Device bottom sheet ────────────────────────────────────────────────
  Widget _buildDeviceBottomSheet(LiveDeviceModel device) {
    final isLive = device.isLive;
    final color =
        !isLive ? Colors.grey : AppTheme.netStatusColor(device.status);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.2), blurRadius: 24),
          ...AppTheme.cardShadow,
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.set_meal_rounded, color: color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(device.name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          )),
                      Text(
                          'ID: ${device.deviceId.length > 8 ? device.deviceId.substring(0, 8).toUpperCase() : device.deviceId.toUpperCase()}',
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                _StatusPill(
                    status: isLive ? device.status : 'offline', color: color),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: AppTheme.divider),
            const SizedBox(height: 16),
            // Coordinates + stats
            Row(
              children: [
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Latitude',
                  value: '${device.latitude.toStringAsFixed(4)}°N',
                ),
                _InfoTile(
                  icon: Icons.explore_outlined,
                  label: 'Longitude',
                  value: '${device.longitude.toStringAsFixed(4)}°E',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _InfoTile(
                  icon: Icons.battery_charging_full_rounded,
                  label: 'Battery',
                  value: '${device.batteryLevel}%',
                ),
                _InfoTile(
                  icon: Icons.access_time_rounded,
                  label: 'Updated',
                  value: _timeAgo(
                      DateTime.fromMillisecondsSinceEpoch(device.lastUpdated)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _dismissSheet();
                      context.push('/nets/${device.deviceId}');
                    },
                    icon: const Icon(Icons.info_outline_rounded, size: 16),
                    label: const Text('Details'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _dismissSheet();
                      context.push('/navigate/${device.deviceId}');
                    },
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const Text('Navigate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: isLive && device.status == 'active'
                          ? Colors.black
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyHint() {
    return Positioned(
      bottom: 160,
      left: 24,
      right: 24,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.add_circle_outline_rounded,
                color: AppTheme.primary, size: 28),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No nets tracked yet',
                      style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600)),
                  SizedBox(height: 2),
                  Text('Tap + to add your first net',
                      style:
                          TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () => context.push('/nets/add'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(dt);
  }
}

// ─── Ocean Map CustomPainter ──────────────────────────────────────────────
class _OceanMapPainter extends CustomPainter {
  final List<LiveDeviceModel> devices;
  final double gridProgress;

  /// 1/zoomLevel — keeps markers constant screen-size while the canvas scales
  final double markerScale;
  _OceanMapPainter(
      {required this.devices,
      required this.gridProgress,
      this.markerScale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    // Background gradient
    final bgPaint = Paint();
    final bgRect = Rect.fromLTWH(0, 0, size.width, size.height);
    bgPaint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFF050C18),
        Color(0xFF071220),
        Color(0xFF0A1628),
        Color(0xFF061018),
      ],
    ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Grid lines
    _drawGrid(canvas, size);

    // Ocean depth circles
    _drawDepthRings(canvas, size);

    // Animated scan line
    _drawScanLine(canvas, size);

    // Coastline-like shapes
    _drawCoastlines(canvas, size);

    // Animated net markers
    _drawNetMarkers(canvas, size);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF0D2640).withOpacity(0.7)
      ..strokeWidth = 0.6
      ..style = PaintingStyle.stroke;

    const cols = 16;
    const rows = 22;
    final cellW = size.width / cols;
    final cellH = size.height / rows;

    for (int c = 0; c <= cols; c++) {
      canvas.drawLine(
        Offset(c * cellW, 0),
        Offset(c * cellW, size.height),
        gridPaint,
      );
    }
    for (int r = 0; r <= rows; r++) {
      canvas.drawLine(
        Offset(0, r * cellH),
        Offset(size.width, r * cellH),
        gridPaint,
      );
    }

    // Brighter coordinate labels at intersections (sparse)
    final dotPaint = Paint()
      ..color = const Color(0xFF00BCD4).withOpacity(0.12)
      ..strokeWidth = 1;
    for (int c = 0; c <= cols; c += 4) {
      for (int r = 0; r <= rows; r += 4) {
        canvas.drawCircle(Offset(c * cellW, r * cellH), 2, dotPaint);
      }
    }
  }

  void _drawDepthRings(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.45;

    for (int i = 1; i <= 5; i++) {
      final paint = Paint()
        ..color = const Color(0xFF004D6D).withOpacity(0.08 + 0.04 * (5 - i))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      canvas.drawCircle(Offset(cx, cy), i * size.width * 0.18, paint);
    }
  }

  void _drawScanLine(Canvas canvas, Size size) {
    // Horizontal scan line drifting top to bottom
    final y = size.height * gridProgress;
    final scanPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          const Color(0xFF00D9FF).withOpacity(0.0),
          const Color(0xFF00D9FF).withOpacity(0.18),
          const Color(0xFF00D9FF).withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, y - 2, size.width, 4))
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), scanPaint);

    // Trailing glow
    final trailPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF00D9FF).withOpacity(0.0),
          const Color(0xFF00D9FF).withOpacity(0.04),
        ],
      ).createShader(Rect.fromLTWH(0, y - 80, size.width, 80))
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, y - 80, size.width, 80), trailPaint);
  }

  void _drawCoastlines(Canvas canvas, Size size) {
    // Stylised landmass shapes (India-ish silhouette hints)
    final landPaint = Paint()
      ..color = const Color(0xFF0D2235).withOpacity(0.7)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = const Color(0xFF1E3A52).withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path1 = Path();
    path1.moveTo(size.width * 0.75, 0);
    path1.lineTo(size.width * 1.0, 0);
    path1.lineTo(size.width * 1.0, size.height * 0.6);
    path1.quadraticBezierTo(size.width * 0.88, size.height * 0.65,
        size.width * 0.82, size.height * 0.5);
    path1.quadraticBezierTo(
        size.width * 0.79, size.height * 0.35, size.width * 0.75, 0);
    canvas.drawPath(path1, landPaint);
    canvas.drawPath(path1, borderPaint);

    final path2 = Path();
    path2.moveTo(0, 0);
    path2.lineTo(size.width * 0.12, 0);
    path2.quadraticBezierTo(size.width * 0.08, size.height * 0.25,
        size.width * 0.05, size.height * 0.45);
    path2.lineTo(0, size.height * 0.5);
    canvas.drawPath(path2, landPaint);
    canvas.drawPath(path2, borderPaint);
  }

  void _drawNetMarkers(Canvas canvas, Size size) {
    // We map Chennai coast approx bounds to the canvas.
    // Lat: 12.0 to 14.0 -> y: size.height to 0.0
    // Lng: 79.5 to 81.5 -> x: 0.0 to size.width
    for (final device in devices) {
      double nx = (device.longitude - 79.5) / 2.0;
      double ny = 1.0 - ((device.latitude - 12.0) / 2.0);

      // Clamp just for visual safety if out of bounds
      if (nx < 0) nx = 0.05;
      if (nx > 1) nx = 0.95;
      if (ny < 0) ny = 0.05;
      if (ny > 1) ny = 0.95;

      final x = size.width * nx;
      final y = size.height * ny;
      final color =
          !device.isLive ? Colors.grey : AppTheme.netStatusColor(device.status);
      _drawSingleMarker(canvas, Offset(x, y), color, markerScale);
    }
  }

  void _drawSingleMarker(Canvas canvas, Offset center, Color color,
      [double scale = 1.0]) {
    // Scale radii/lengths so markers stay constant on-screen while canvas zooms
    final r1 = 28.0 * scale;
    final r2 = 40.0 * scale;
    final rc = 8.0 * scale;
    final rw = 3.0 * scale;
    final arm = 50.0 * scale;
    final gap = 28.0 * scale;

    // Outer rings
    canvas.drawCircle(
        center,
        r1,
        Paint()
          ..color = color.withOpacity(0.15)
          ..style = PaintingStyle.fill);
    canvas.drawCircle(
        center,
        r2,
        Paint()
          ..color = color.withOpacity(0.08)
          ..style = PaintingStyle.fill);

    // Core dot
    canvas.drawCircle(
        center,
        rc,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill);

    // Inner white dot
    canvas.drawCircle(
        center,
        rw,
        Paint()
          ..color = Colors.white.withOpacity(0.9)
          ..style = PaintingStyle.fill);

    // Cross-hair lines
    final linePaint = Paint()
      ..color = color.withOpacity(0.4)
      ..strokeWidth = 0.8 * scale;
    canvas.drawLine(Offset(center.dx - arm, center.dy),
        Offset(center.dx - gap, center.dy), linePaint);
    canvas.drawLine(Offset(center.dx + gap, center.dy),
        Offset(center.dx + arm, center.dy), linePaint);
    canvas.drawLine(Offset(center.dx, center.dy - arm),
        Offset(center.dx, center.dy - gap), linePaint);
    canvas.drawLine(Offset(center.dx, center.dy + gap),
        Offset(center.dx, center.dy + arm), linePaint);
  }

  @override
  bool shouldRepaint(_OceanMapPainter old) =>
      old.gridProgress != gridProgress || old.markerScale != markerScale;
}

// ─── Helper Widgets ───────────────────────────────────────────────────────

/// A tiny pulsing dot used in the top bar LIVE indicator
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withOpacity(0.5 + 0.5 * _ctrl.value),
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(0.4 * _ctrl.value),
              blurRadius: 6 * _ctrl.value,
              spreadRadius: 2 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final int count;
  final Color color;
  final IconData icon;
  const _StatusBadge(
      {required this.count, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text('$count',
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  final Color color;
  const _StatusPill({required this.status, required this.color});

  String get _label {
    switch (status.toLowerCase()) {
      case 'active':
        return 'SAFE';
      case 'drifting':
        return 'DRIFTING';
      case 'lost':
        return 'ALERT';
      default:
        return status.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _MapFab extends StatelessWidget {
  final String id;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final String tooltip;
  const _MapFab({
    required this.id,
    required this.icon,
    required this.onTap,
    required this.color,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          key: Key(id),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textMuted, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 10)),
                Text(value,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
