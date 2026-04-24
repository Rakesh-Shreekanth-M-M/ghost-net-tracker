import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class BatteryBar extends StatelessWidget {
  final int level; // 0–100
  const BatteryBar({super.key, required this.level});

  Color get _color {
    if (level > 60) return AppTheme.safe;
    if (level > 30) return AppTheme.drifting;
    return AppTheme.lost;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: level / 100,
              backgroundColor: AppTheme.surfaceElevated,
              color: _color,
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$level%',
          style: TextStyle(
            color: _color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
