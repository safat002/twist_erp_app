import 'package:flutter/material.dart';

enum BannerTone { info, success, error }

class AlertBanner extends StatelessWidget {
  const AlertBanner({super.key, required this.message, this.tone = BannerTone.info});

  final String message;
  final BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      BannerTone.success => Colors.green.shade600,
      BannerTone.error => Colors.red.shade600,
      _ => Colors.blue.shade600,
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
