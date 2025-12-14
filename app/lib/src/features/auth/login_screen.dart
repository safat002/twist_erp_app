import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth_service.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_field.dart';
import '../../widgets/alert_banner.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text('Welcome back', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('Sign in to start scanning and uploading securely.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 32),
              AppTextField(
                label: 'Username',
                onChanged: controller.setUsername,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Password',
                obscureText: true,
                onChanged: controller.setPassword,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Device name',
                initialValue: authState.deviceName,
                onChanged: controller.setDeviceName,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: authState.platform,
                decoration: const InputDecoration(labelText: 'Platform'),
                items: const [
                  DropdownMenuItem(value: 'android', child: Text('Android')),
                  DropdownMenuItem(value: 'ios', child: Text('iOS')),
                ],
                onChanged: controller.setPlatform,
              ),
              const Spacer(),
              if (authState.error != null)
                AlertBanner(message: authState.error!, tone: BannerTone.error),
              PrimaryButton(
                text: authState.isLoading ? 'Signing in...' : 'Sign in',
                onPressed: authState.isLoading ? null : () => controller.login(context),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
