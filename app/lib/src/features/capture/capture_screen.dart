import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/capture_service.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/alert_banner.dart';

class CaptureScreen extends ConsumerWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(captureControllerProvider);
    final controller = ref.read(captureControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Capture document')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.black,
              child: state.previewImage != null
                  ? Image.memory(state.previewImage!, fit: BoxFit.contain)
                  : const Center(
                      child: Text('Tap the camera to capture a page', style: TextStyle(color: Colors.white70)),
                    ),
            ),
          ),
          if (state.error != null)
            AlertBanner(message: state.error!, tone: BannerTone.error),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    text: 'Retake',
                    onPressed: state.isLoading ? null : controller.resetCapture,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    text: state.isLoading ? 'Uploading...' : 'Upload',
                    onPressed: state.isLoading ? null : controller.upload,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: state.isLoading ? null : controller.capture,
        child: const Icon(Icons.camera_alt),
      ),
    );
  }
}
