const fs = require('fs');

let code = fs.readFileSync('trace_app/lib/features/dashboard/home_map_screen.dart', 'utf8');

// Replace _buildDeviceList which was originally _buildDemoNetList, but wait, the signarture is already changed? Oh no, I didn't change the method signature in the file! I only changed the invocation in `build`.
// The file currently has `Widget _buildDemoNetList() {` around line 460.
// Let's replace from `Widget _buildDemoNetList() {` to `Widget _buildEmptyHint() {`
let startIdx = code.indexOf('Widget _buildDemoNetList() {');
if (startIdx === -1) {
  startIdx = code.indexOf('Widget _buildDeviceList(List<LiveDeviceModel> devices) {');
}
const endIdx = code.indexOf('Widget _buildEmptyHint() {');

const replacement = `Widget _buildDeviceList(List<LiveDeviceModel> devices) {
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
                Icon(Icons.radar_rounded,
                    color: AppTheme.primary, size: 14),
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
                final color = !isLive ? Colors.grey : AppTheme.netStatusColor(device.status);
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
                            if (isLive) AnimatedBuilder(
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
                            ) else Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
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
                            Text('\${device.latitude.toStringAsFixed(4)}°N  \${device.longitude.toStringAsFixed(4)}°E',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 10,
                                )),
                            const SizedBox(height: 6),
                            _StatusPill(status: isLive ? device.status : 'offline', color: color),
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
    final color = !isLive ? Colors.grey : AppTheme.netStatusColor(device.status);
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
                      Text('ID: \${device.deviceId.length > 8 ? device.deviceId.substring(0, 8).toUpperCase() : device.deviceId.toUpperCase()}',
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                _StatusPill(status: isLive ? device.status : 'offline', color: color),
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
                  value: '\${device.latitude.toStringAsFixed(4)}°N',
                ),
                _InfoTile(
                  icon: Icons.explore_outlined,
                  label: 'Longitude',
                  value: '\${device.longitude.toStringAsFixed(4)}°E',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _InfoTile(
                  icon: Icons.battery_charging_full_rounded,
                  label: 'Battery',
                  value: '\${device.batteryLevel}%',
                ),
                _InfoTile(
                  icon: Icons.access_time_rounded,
                  label: 'Updated',
                  value: _timeAgo(DateTime.fromMillisecondsSinceEpoch(device.lastUpdated)),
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
                      context.push('/nets/\${device.deviceId}');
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
                       context.push('/navigate/\${device.deviceId}');
                    },
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const Text('Navigate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: isLive && device.status == 'active' ? Colors.black : Colors.white,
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

  `;

const newCode = code.substring(0, startIdx) + replacement + code.substring(endIdx);
fs.writeFileSync('trace_app/lib/features/dashboard/home_map_screen.dart', newCode);
console.log('Successfully updated list and bottom sheet methods');

// Also update `_OceanMapPainter` and `_drawNetMarkers`
let paintCode = fs.readFileSync('trace_app/lib/features/dashboard/home_map_screen.dart', 'utf8');
const paintStartIdx = paintCode.indexOf('class _OceanMapPainter extends CustomPainter {');
const paintEndIdx = paintCode.indexOf('bool shouldRepaint(_OceanMapPainter old) =>');

let newPaint = `class _OceanMapPainter extends CustomPainter {
  final List<LiveDeviceModel> devices;
  final double gridProgress;
  /// 1/zoomLevel — keeps markers constant screen-size while the canvas scales
  final double markerScale;
  _OceanMapPainter({required this.devices, required this.gridProgress, this.markerScale = 1.0});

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
        ..color =
            const Color(0xFF004D6D).withOpacity(0.08 + 0.04 * (5 - i))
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
    path1.quadraticBezierTo(
        size.width * 0.88, size.height * 0.65, size.width * 0.82, size.height * 0.5);
    path1.quadraticBezierTo(
        size.width * 0.79, size.height * 0.35, size.width * 0.75, 0);
    canvas.drawPath(path1, landPaint);
    canvas.drawPath(path1, borderPaint);

    final path2 = Path();
    path2.moveTo(0, 0);
    path2.lineTo(size.width * 0.12, 0);
    path2.quadraticBezierTo(
        size.width * 0.08, size.height * 0.25, size.width * 0.05, size.height * 0.45);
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
      final color = !device.isLive ? Colors.grey : AppTheme.netStatusColor(device.status);
      _drawSingleMarker(canvas, Offset(x, y), color, markerScale);
    }
  }

  void _drawSingleMarker(Canvas canvas, Offset center, Color color,
      [double scale = 1.0]) {
    // Scale radii/lengths so markers stay constant on-screen while canvas zooms
    final r1  = 28.0 * scale;
    final r2  = 40.0 * scale;
    final rc  = 8.0  * scale;
    final rw  = 3.0  * scale;
    final arm = 50.0 * scale;
    final gap = 28.0 * scale;

    // Outer rings
    canvas.drawCircle(center, r1,
        Paint()..color = color.withOpacity(0.15)..style = PaintingStyle.fill);
    canvas.drawCircle(center, r2,
        Paint()..color = color.withOpacity(0.08)..style = PaintingStyle.fill);

    // Core dot
    canvas.drawCircle(center, rc,
        Paint()..color = color..style = PaintingStyle.fill);

    // Inner white dot
    canvas.drawCircle(center, rw,
        Paint()..color = Colors.white.withOpacity(0.9)..style = PaintingStyle.fill);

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
  `;

paintCode = paintCode.substring(0, paintStartIdx) + newPaint + paintCode.substring(paintEndIdx);
fs.writeFileSync('trace_app/lib/features/dashboard/home_map_screen.dart', paintCode);
console.log('Successfully updated _OceanMapPainter');

// Fix shouldRepaint
paintCode = fs.readFileSync('trace_app/lib/features/dashboard/home_map_screen.dart', 'utf8');
paintCode = paintCode.replace(
  'bool shouldRepaint(_OceanMapPainter old) =>\\n      old.gridProgress != gridProgress || old.markerScale != markerScale;',
  'bool shouldRepaint(_OceanMapPainter old) => true; // simplified'
);
fs.writeFileSync('trace_app/lib/features/dashboard/home_map_screen.dart', paintCode);

