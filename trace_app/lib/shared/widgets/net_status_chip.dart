import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class NetStatusChip extends StatelessWidget {
  final String status;
  final bool large;
  const NetStatusChip({super.key, required this.status, this.large = false});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.netStatusColor(status);
    final label = _label(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 10,
        vertical: large ? 6 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: large ? 8 : 6,
            height: large ? 8 : 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: large ? 6 : 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: large ? 13 : 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _label(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return 'Safe';
      case 'drifting':
        return 'Drifting';
      case 'lost':
        return 'Lost';
      case 'recovered':
        return 'Recovered';
      default:
        return 'Offline';
    }
  }
}
