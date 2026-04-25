import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/net_model.dart';
import '../../data/repositories/nets_repository.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/providers/live_integration_provider.dart';
import '../../shared/widgets/net_status_chip.dart';

class NetDetailScreen extends ConsumerWidget {
  final String netId;
  const NetDetailScreen({super.key, required this.netId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netAsync = ref.watch(netDetailProvider(netId));

    return netAsync.when(
      data: (net) {
        if (net == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Net Detail')),
            body: const Center(
                child: Text('Net not found',
                    style: TextStyle(color: AppTheme.textMuted))),
          );
        }
        return _NetDetailContent(net: net);
      },
      loading: () => Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Loading Net...')),
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      ),
      error: (e, st) => Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text('Failed to load net data.\n$e', 
              textAlign: TextAlign.center, 
              style: const TextStyle(color: AppTheme.lost)),
          ),
        ),
      ),
    );
  }
}

class _NetDetailContent extends ConsumerWidget {
  final NetModel net;
  const _NetDetailContent({required this.net});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveDevices = ref.watch(liveDevicesProvider).value ?? [];
    final loc = liveDevices.cast<LiveDeviceModel?>().firstWhere(
      (d) => d?.deviceId == net.deviceId,
      orElse: () => null,
    );
    
    final unackAlerts = ref.watch(deviceAlertsProvider(net.deviceId)).value ?? [];
    final hasAlert = unackAlerts.isNotEmpty;
    final alertData = hasAlert ? unackAlerts.first : null;

    final color = AppTheme.netStatusColor(net.status);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ─────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(net.netName,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.3), AppTheme.surface],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.set_meal_rounded, color: color, size: 32),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppTheme.lost),
                onPressed: () => _confirmDelete(context, ref),
              ),
            ],
          ),

          // ── Content ─────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (hasAlert)
                  _buildAlertBanner(context, ref, alertData!),
                if (hasAlert) const SizedBox(height: 16),
                // Status card
                _buildStatusCard(context, net, loc, color),
                const SizedBox(height: 16),
                // Sensors row
                if (loc != null) _buildSensorsSection(loc),
                if (loc != null) const SizedBox(height: 16),
                // Device info
                _buildDeviceInfo(net),
                const SizedBox(height: 16),
                // Actions
                _buildActions(context, net, loc),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(
      BuildContext context, NetModel net, LiveDeviceModel? loc, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (loc != null && loc.isLive)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Colors.greenAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      const Text('Status',
                          style: TextStyle(
                              color: AppTheme.textMuted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  NetStatusChip(status: (loc != null && loc.status == 'CRITICAL_SNAG') ? 'lost' : net.status, large: true),
                ],
              ),
              if (loc != null)
                CircularPercentIndicator(
                  radius: 40,
                  lineWidth: 6,
                  percent: loc.batteryLevel / 100,
                  center: Text(
                    '${loc.batteryLevel}%',
                    style: TextStyle(
                      color: _batteryColor(loc.batteryLevel),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  progressColor: _batteryColor(loc.batteryLevel),
                  backgroundColor: AppTheme.surfaceElevated,
                  circularStrokeCap: CircularStrokeCap.round,
                ),
            ],
          ),
          if (loc != null) ...[
            const SizedBox(height: 16),
            const Divider(color: AppTheme.divider),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on_rounded,
                    color: AppTheme.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '±${loc.accuracy.toStringAsFixed(0)}m',
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time_rounded,
                    color: AppTheme.textMuted, size: 14),
                const SizedBox(width: 8),
                Text(
                  'Last updated: ${DateFormat('HH:mm:ss, MMM d').format(DateTime.fromMillisecondsSinceEpoch(loc.lastUpdated))}',
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSensorsSection(LiveDeviceModel loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sensor Data',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SensorCard(
                icon: Icons.signal_cellular_alt_rounded,
                label: 'Signal',
                value: loc.signalLabel,
                sub: '${loc.signal} dBm',
                color: _signalColor(loc.signal),
                progress: loc.signalPercent / 100,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SensorCard(
                icon: Icons.link_rounded,
                label: 'Rope',
                value: '${loc.ropeStrength.toStringAsFixed(0)}%',
                sub: loc.ropeStrength > 50 ? 'Intact' : 'Tension!',
                color: loc.ropeStrength > 50
                    ? AppTheme.safe
                    : AppTheme.drifting,
                progress: loc.ropeStrength / 100,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SensorCard(
                icon: Icons.speed_rounded,
                label: 'Accel X',
                value: '${loc.ax.toStringAsFixed(1)}g',
                sub: 'Lateral',
                color: AppTheme.textSecondary,
                progress: null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SensorCard(
                icon: Icons.height_rounded,
                label: 'Accel Z',
                value: '${loc.az.toStringAsFixed(1)}g',
                sub: 'Vertical',
                color: AppTheme.textSecondary,
                progress: null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAlertBanner(BuildContext context, WidgetRef ref, Map<String, dynamic> alertData) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.lost.withOpacity(0.1),
        border: Border.all(color: AppTheme.lost),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppTheme.lost, size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('🚨 NET SNAP DETECTED', 
                    style: TextStyle(color: AppTheme.lost, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Jerk Force: ${alertData['jerkForce'] ?? 0}g - Immediate retrieval required.',
              style: const TextStyle(color: AppTheme.textPrimary)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.lost),
              onPressed: () async {
                final id = alertData['id'];
                await FirebaseFirestore.instance.collection('alerts').doc(id).update({'acknowledged': true});
              },
              child: const Text('ACKNOWLEDGE ALERT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDeviceInfo(NetModel net) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Device Info',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 14),
          _InfoRow(label: 'Device ID', value: net.deviceId),
          _InfoRow(label: 'Net Type', value: _capitalize(net.netType)),
          _InfoRow(label: 'Fishery Zone', value: net.fisheryZone.isEmpty ? '—' : net.fisheryZone),
          _InfoRow(
              label: 'Added',
              value: DateFormat('MMM d, yyyy').format(net.createdAt)),
        ],
      ),
    );
  }

  Widget _buildActions(
      BuildContext context, NetModel net, LiveDeviceModel? loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () => context.push('/navigate/${net.netId}'),
          icon: const Icon(Icons.navigation_rounded),
          label: const Text('Navigate to Net'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () {
            if (loc != null) {
              context.push(
                  '/history/${net.deviceId}?netName=${Uri.encodeComponent(net.netName)}');
            }
          },
          icon: const Icon(Icons.history_rounded),
          label: const Text('Location History'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () {
            if (loc != null) {
              launchUrl(Uri.parse(
                  'https://maps.google.com?q=${loc.latitude},${loc.longitude}'));
            }
          },
          icon: const Icon(Icons.open_in_new_rounded),
          label: const Text('Open in Google Maps'),
          style: OutlinedButton.styleFrom(foregroundColor: AppTheme.textSecondary),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        title: const Text('Remove Net',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Text(
          'Remove "${net.netName}" from tracking? This cannot be undone.',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close confirm dialog
              final uid = ref.read(currentUserIdProvider) ?? '';

              // Show blocking loading dialog
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary),
                ),
              );

              try {
                // Utilizing the updated Cloud Firestore repository
                await ref.read(netsRepositoryProvider).deleteNet(
                      net.netId,
                      uid,
                      net.deviceId,
                    );
                if (context.mounted) {
                  Navigator.pop(context); // Pop loading dialog
                  context.go('/dashboard/nets');
                }
              } catch (error) {
                if (context.mounted) {
                  Navigator.pop(context); // Pop loading dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete net: $error'),
                      backgroundColor: AppTheme.lost,
                    ),
                  );
                }
              }
            },
            child: const Text('Remove',
                style: TextStyle(color: AppTheme.lost)),
          ),
        ],
      ),
    );
  }

  Color _batteryColor(int level) {
    if (level > 40) return AppTheme.safe;
    if (level > 20) return AppTheme.drifting;
    return AppTheme.lost;
  }

  Color _signalColor(double signal) {
    if (signal >= 0.7) return AppTheme.safe;
    if (signal >= 0.4) return AppTheme.drifting;
    return AppTheme.lost;
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─── Helper widgets ───────────────────────────────────────────────────────

class _SensorCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;
  final double? progress;
  const _SensorCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(label,
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          Text(sub,
              style: const TextStyle(
                  color: AppTheme.textMuted, fontSize: 11)),
          if (progress != null) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: AppTheme.surfaceElevated,
              color: color,
              borderRadius: BorderRadius.circular(3),
              minHeight: 4,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 12)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
