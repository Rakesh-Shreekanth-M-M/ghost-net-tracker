import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/nets_repository.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/trace_button.dart';
import '../../shared/widgets/trace_text_field.dart';

class AddNetScreen extends ConsumerStatefulWidget {
  const AddNetScreen({super.key});

  @override
  ConsumerState<AddNetScreen> createState() => _AddNetScreenState();
}

class _AddNetScreenState extends ConsumerState<AddNetScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _deviceIdCtrl = TextEditingController();
  final _zoneCtrl = TextEditingController();
  String _netType = 'gillnet';
  bool _isLoading = false;

  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose();
    _deviceIdCtrl.dispose();
    _zoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    setState(() => _isLoading = true);
    
    String sanitizeDeviceId(String input) {
      return input
        .replaceAll('.', '-')
        .replaceAll('#', '-')
        .replaceAll('\$', '-')
        .replaceAll('[', '-')
        .replaceAll(']', '-')
        .replaceAll('/', '-');
    }
    String safeDeviceId = sanitizeDeviceId(_deviceIdCtrl.text.trim());

    try {
      await ref.read(netsRepositoryProvider).addNet(
            name: _nameCtrl.text.trim(),
            deviceId: safeDeviceId,
            netType: _netType,
            fisheryZone: _zoneCtrl.text.trim(),
          );
      if (mounted) {
        Navigator.pop(context); // close modal on success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add net: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false); // ALWAYS runs
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Add New Net'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: FadeTransition(
        opacity: _animCtrl,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header illustration
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGlow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.glassBorder),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.set_meal_rounded,
                          color: AppTheme.primary, size: 40),
                      SizedBox(width: 16),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('New Net',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              )),
                          Text('Register your ESP32 device',
                              style: TextStyle(
                                  color: AppTheme.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                const Text('Net Information',
                    style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),

                TraceTextField(
                  id: 'add_net_name',
                  controller: _nameCtrl,
                  label: 'Net Name',
                  hint: 'e.g., Morning Catch Net A',
                  prefixIcon: Icons.set_meal_rounded,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Enter a name for this net' : null,
                ),
                const SizedBox(height: 16),
                TraceTextField(
                  id: 'add_device_id',
                  controller: _deviceIdCtrl,
                  label: 'Device ID',
                  hint: 'Device ID (e.g. ghost-net-001)',
                  helperText: 'Use the DEVICE_ID from your ESP32 code, not the IP address',
                  prefixIcon: Icons.memory_rounded,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Enter the device ID printed on your ESP32';
                    }
                    if (v.contains('.') && RegExp(r'\d+\.\d+\.\d+\.\d+').hasMatch(v)) {
                      return 'Please use Device ID like: ghost-net-001, not IP address';
                    }
                    if (v.contains('.') || v.contains('#') || v.contains('\$') || v.contains('[') || v.contains(']') || v.contains('/')) {
                      return 'Device ID cannot contain dots or special characters.\nUse format: ghost-net-001';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TraceTextField(
                  id: 'add_fishery_zone',
                  controller: _zoneCtrl,
                  label: 'Fishery Zone (optional)',
                  hint: 'e.g., Bay of Bengal, Zone 3',
                  prefixIcon: Icons.map_outlined,
                ),
                const SizedBox(height: 24),

                const Text('Net Type',
                    style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _buildNetTypeSelector(),
                const SizedBox(height: 32),

                // Info box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.glassBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.glassBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppTheme.primary, size: 18),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'The Device ID is the MAC address of your ESP32 device. It starts sending data once connected to Wi-Fi.',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                TraceButton(
                  id: 'add_net_submit',
                  label: 'Add Net',
                  onPressed: _submit,
                  isLoading: _isLoading,
                  icon: Icons.add_rounded,
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNetTypeSelector() {
    final types = [
      {'value': 'gillnet', 'label': 'Gill Net', 'icon': Icons.grid_on_rounded},
      {'value': 'trawl', 'label': 'Trawl', 'icon': Icons.waves_rounded},
      {'value': 'other', 'label': 'Other', 'icon': Icons.more_horiz_rounded},
    ];

    return Row(
      children: types.map((t) {
        final isSelected = _netType == t['value'];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _netType = t['value'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryGlow
                    : AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      isSelected ? AppTheme.primary : AppTheme.border,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(t['icon'] as IconData,
                      color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                      size: 22),
                  const SizedBox(height: 6),
                  Text(
                    t['label'] as String,
                    style: TextStyle(
                      color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
