import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/capture_service.dart';
import '../../widgets/alert_banner.dart';
import '../../widgets/primary_button.dart';

class QrScannerScreen extends ConsumerWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(captureControllerProvider);
    final controller = ref.read(captureControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR to claim')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                MobileScanner(onDetect: controller.onQrDetected),
                if (state.error != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: AlertBanner(message: state.error!, tone: BannerTone.error),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(
              text: state.isLoading ? 'Claiming...' : 'Back',
              onPressed: state.isLoading ? null : () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }
}
