import 'package:flutter/material.dart';

class StatusStepper extends StatelessWidget {
  const StatusStepper({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final steps = [
      _Step(label: 'Captured', key: 'captured'),
      _Step(label: 'Uploaded', key: 'uploaded'),
      _Step(label: 'Processing', key: 'extracting'),
      _Step(label: 'Done', key: 'delivered'),
    ];
    int activeIndex = steps.indexWhere((s) => s.key == status);
    if (activeIndex == -1) activeIndex = 0;

    return Column(
      children: [
        for (var i = 0; i < steps.length; i++) _buildRow(context, steps[i], i <= activeIndex),
      ],
    );
  }

  Widget _buildRow(BuildContext context, _Step step, bool active) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: active ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
        child: Icon(active ? Icons.check : Icons.circle, color: Colors.white, size: 16),
      ),
      title: Text(step.label),
    );
  }
}

class _Step {
  _Step({required this.label, required this.key});
  final String label;
  final String key;
}
