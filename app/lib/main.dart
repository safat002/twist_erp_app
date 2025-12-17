import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app.dart';
import 'src/config/environment.dart';
import 'src/services/settings_service.dart';
import 'src/services/logging_service.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Initialize environment configuration
    initializeEnvironment();

    // Initialize logging service
    await LoggingService.instance.initialize();

    // Set preferred orientations
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Initialize SharedPreferences
    final sharedPreferences = await SharedPreferences.getInstance();

    // Initialize Sentry for crash reporting
    if (appConfig.sentryDsn.isNotEmpty) {
      await SentryFlutter.init(
        (options) {
          options.dsn = appConfig.sentryDsn;
          options.environment = appConfig.environmentName.toLowerCase();
          options.tracesSampleRate = appConfig.isProduction ? 0.2 : 1.0;
          options.attachStacktrace = true;
          options.enableAutoSessionTracking = true;
          options.sendDefaultPii = false;
          options.debug = appConfig.enableLogging;

          // Add release info
          options.release = 'twist_mobile_app@1.0.0+1';
          options.dist = '1';
        },
        appRunner: () => _runApp(sharedPreferences),
      );
    } else {
      // Run without Sentry if DSN not configured
      _runApp(sharedPreferences);
    }
  }, (error, stackTrace) {
    // Log uncaught errors
    log.fatal(
      'Uncaught error in zone',
      error: error,
      stackTrace: stackTrace,
    );
  });
}

void _runApp(SharedPreferences sharedPreferences) {
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const TwistApp(),
    ),
  );
}
