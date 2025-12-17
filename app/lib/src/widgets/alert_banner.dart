import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum BannerTone { info, success, error, warning }

class AlertBanner extends StatelessWidget {
  const AlertBanner({super.key, required this.message, this.tone = BannerTone.info});

  final String message;
  final BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final (color, bgColor, icon) = switch (tone) {
      BannerTone.success => (TwistColors.success, TwistColors.successLight, Icons.check_circle_outline),
      BannerTone.error => (TwistColors.danger, TwistColors.dangerLight, Icons.error_outline),
      BannerTone.warning => (TwistColors.warning, TwistColors.warningLight, Icons.warning_amber_outlined),
      _ => (TwistColors.info, TwistColors.infoLight, Icons.info_outline),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
