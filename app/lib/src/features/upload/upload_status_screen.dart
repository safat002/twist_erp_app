import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/capture_service.dart';
import '../../widgets/status_stepper.dart';

class UploadStatusScreen extends ConsumerWidget {
  const UploadStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(captureControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Upload status')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            StatusStepper(status: state.status),
            const SizedBox(height: 24),
            if (state.result != null)
              Card(
                child: ListTile(
                  title: Text('Document type: '),
                  subtitle: Text('Confidence: %'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
