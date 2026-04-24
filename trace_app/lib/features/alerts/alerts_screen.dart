import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/alert_model.dart';
import '../../data/repositories/alerts_repository.dart';
import '../../shared/providers/app_providers.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  String _filterSeverity = 'all';

  @override
  Widget build(BuildContext context) {
    final alertsAsync = ref.watch(alertsStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Alerts'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list_rounded),
            color: AppTheme.surfaceCard,
            onSelected: (v) => setState(() => _filterSeverity = v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'all', child: Text('All')),
              const PopupMenuItem(value: 'high', child: Text('High')),
              const PopupMenuItem(value: 'medium', child: Text('Medium')),
              const PopupMenuItem(value: 'low', child: Text('Low')),
            ],
          ),
        ],
      ),
      body: alertsAsync.when(
        data: (alerts) {
          final filtered = _filterSeverity == 'all'
              ? alerts
              : alerts
                  .where((a) => a.severity == _filterSeverity)
                  .toList();
          if (filtered.isEmpty) return _buildEmpty();
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              return _AlertCard(
                alert: filtered[index],
                onAcknowledge: () => ref
                    .read(alertsRepositoryProvider)
                    .acknowledgeAlert(filtered[index].alertId),
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
        error: (e, _) => Center(
          child: Text('$e', style: const TextStyle(color: AppTheme.lost)),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.safe.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline_rounded,
                color: AppTheme.safe, size: 36),
          ),
          const SizedBox(height: 16),
          const Text('All Clear!',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 8),
          const Text(
            'No active alerts. Your nets are\nbeing monitored continuously.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatefulWidget {
  final AlertModel alert;
  final VoidCallback onAcknowledge;
  const _AlertCard({required this.alert, required this.onAcknowledge});

  @override
  State<_AlertCard> createState() => _AlertCardState();
}

class _AlertCardState extends State<_AlertCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (!widget.alert.acknowledged &&
        widget.alert.severity == 'high') {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final color = AppTheme.alertSeverityColor(alert.severity);
    final isUnack = !alert.acknowledged;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glowOpacity = !isUnack || alert.severity != 'high'
            ? 0.0
            : 0.1 + (_controller.value * 0.15);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnack ? color.withOpacity(0.4) : AppTheme.border,
              width: isUnack ? 1.5 : 1,
            ),
            boxShadow: isUnack
                ? [
                    BoxShadow(
                      color: color.withOpacity(glowOpacity),
                      blurRadius: 16,
                      spreadRadius: 2,
                    )
                  ]
                : AppTheme.cardShadow,
          ),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Alert icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(alert.typeIcon, style: const TextStyle(fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              alert.typeLabel,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          // Severity chip
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              alert.severity.toUpperCase(),
                              style: TextStyle(
                                color: color,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (alert.netName != null)
                        Text(
                          alert.netName!,
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 11),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              alert.message,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.access_time_rounded,
                    color: AppTheme.textMuted, size: 12),
                const SizedBox(width: 4),
                Text(
                  _timeAgo(alert.timestamp),
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 11),
                ),
                const Spacer(),
                if (!alert.acknowledged)
                  TextButton.icon(
                    onPressed: widget.onAcknowledge,
                    icon: const Icon(Icons.check_rounded, size: 14),
                    label: const Text('Acknowledge',
                        style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.safe,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                    ),
                  )
                else
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded,
                          color: AppTheme.safe, size: 13),
                      SizedBox(width: 4),
                      Text('Acknowledged',
                          style: TextStyle(
                              color: AppTheme.safe,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
              ],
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
    return DateFormat('MMM d, HH:mm').format(dt);
  }
}
