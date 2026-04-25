import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/net_model.dart';
import '../../shared/providers/app_providers.dart';
import '../../data/repositories/nets_repository.dart';
import '../../shared/widgets/net_status_chip.dart';

class NetListScreen extends ConsumerWidget {
  const NetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netsAsync = ref.watch(netsStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Nets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: AppTheme.primary),
            onPressed: () => context.push('/nets/add'),
            tooltip: 'Add Net',
          ),
        ],
      ),
      body: netsAsync.when(
        data: (nets) {
          if (nets.isEmpty) return _buildEmpty(context);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: nets.length,
            itemBuilder: (context, index) {
              return _NetCard(net: nets[index]);
            },
          );
        },
        loading: () => _buildLoading(),
        error: (e, st) => Center(
          child:
              Text('Error: $e', style: const TextStyle(color: AppTheme.lost)),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/nets/add'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Net',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppTheme.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.set_meal_rounded,
                color: AppTheme.textMuted, size: 40),
          ),
          const SizedBox(height: 20),
          const Text('No Nets Yet',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 8),
          const Text(
            'Add your fishing nets to start\nreal-time tracking with TRACE',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => context.push('/nets/add'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add First Net'),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (_, __) => const _NetCardSkeleton(),
    );
  }
}

class _NetCard extends ConsumerWidget {
  final NetModel net;
  const _NetCard({required this.net});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = AppTheme.netStatusColor(net.status);

    return GestureDetector(
      onTap: () => context.push('/dashboard/nets/${net.netId}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: AppTheme.cardGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.2)),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Status indicator + icon
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.set_meal_rounded, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              // Net info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            net.netName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        NetStatusChip(status: net.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.memory_rounded,
                            color: AppTheme.textMuted, size: 12),
                        const SizedBox(width: 4),
                        Text(
                          net.deviceId.isEmpty ? 'NO ID' : net.deviceId,
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 11),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.category_rounded,
                            color: AppTheme.textMuted, size: 12),
                        const SizedBox(width: 4),
                        Text(
                          net.netType.toUpperCase(),
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (net.lastBattery != null) ...[
                          Icon(
                            _batteryIcon(net.lastBattery!),
                            color: _batteryColor(net.lastBattery!),
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${net.lastBattery}%',
                            style: TextStyle(
                                color: _batteryColor(net.lastBattery!),
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 12),
                        ],
                        const Icon(Icons.access_time_rounded,
                            color: AppTheme.textMuted, size: 12),
                        const SizedBox(width: 3),
                        Text(
                          _timeAgo(net.lastUpdated),
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.lost, size: 20),
                onPressed: () {
                  ref.read(netsRepositoryProvider)
                     .deleteNet(net.netId, net.linkedUserId, net.deviceId);
                },
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  IconData _batteryIcon(int level) {
    if (level > 60) return Icons.battery_full_rounded;
    if (level > 30) return Icons.battery_4_bar_rounded;
    if (level > 15) return Icons.battery_2_bar_rounded;
    return Icons.battery_alert_rounded;
  }

  Color _batteryColor(int level) {
    if (level > 40) return AppTheme.safe;
    if (level > 20) return AppTheme.drifting;
    return AppTheme.lost;
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d, HH:mm').format(dt);
  }
}

class _NetCardSkeleton extends StatelessWidget {
  const _NetCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      height: 82,
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }
}
