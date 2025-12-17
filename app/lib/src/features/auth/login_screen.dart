import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_field.dart';
import '../../widgets/alert_banner.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: size.height - MediaQuery.of(context).padding.top - MediaQuery.of(context).padding.bottom,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 48),

                  // Logo and Header Section
                  Center(
                    child: Column(
                      children: [
                        // App Logo
                        SvgPicture.asset(
                          'assets/images/twist_erp_logo_final.svg',
                          width: 100,
                          height: 100,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'TWIST ERP',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: TwistColors.lightTextPrimary,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Complete business ecosystem',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: TwistColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 48),

                  // Login Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: TwistColors.lightSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: TwistColors.lightBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sign In',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Enter your credentials to continue',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 24),

                        // Error Banner
                        if (authState.error != null) ...[
                          AlertBanner(
                            message: authState.error!,
                            tone: BannerTone.error,
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Username Field
                        AppTextField(
                          label: 'Username',
                          hint: 'Enter your username',
                          prefixIcon: const Icon(Icons.person_outline),
                          onChanged: controller.setUsername,
                        ),
                        const SizedBox(height: 16),

                        // Password Field
                        AppTextField(
                          label: 'Password',
                          hint: 'Enter your password',
                          obscureText: true,
                          prefixIcon: const Icon(Icons.lock_outline),
                          onChanged: controller.setPassword,
                        ),
                        const SizedBox(height: 24),

                        // Sign In Button
                        PrimaryButton(
                          text: authState.isLoading ? 'Signing in...' : 'Sign In',
                          onPressed: authState.isLoading
                              ? null
                              : () async {
                                  final success = await controller.login(context);
                                  if (success && context.mounted) {
                                    context.go('/home');
                                  }
                                },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Server Status Card
                  if (settings.isApiConfigured) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: TwistColors.lightSurfaceRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: TwistColors.lightBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: TwistColors.success.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.cloud_done_rounded,
                              color: TwistColors.success,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Connected Server',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: TwistColors.lightTextMuted,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  settings.normalizedApiBaseUrl,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: TwistColors.lightTextPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.push('/settings'),
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // No server configured warning
                    GestureDetector(
                      onTap: () => context.push('/settings'),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: TwistColors.warningLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: TwistColors.warning.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: TwistColors.warning.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.warning_amber_rounded,
                                color: TwistColors.warning,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'No Server Configured',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: TwistColors.lightTextPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tap to configure your server',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: TwistColors.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: TwistColors.lightTextMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 48),

                  // Footer
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24, top: 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: () => context.push('/settings'),
                              icon: const Icon(Icons.settings_outlined, size: 18),
                              label: const Text('Settings'),
                              style: TextButton.styleFrom(
                                foregroundColor: TwistColors.lightTextMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Twist ERP v1.0.0',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: TwistColors.lightTextMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
