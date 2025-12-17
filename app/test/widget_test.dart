import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:twist_mobile_app/src/app.dart';
import 'package:twist_mobile_app/src/services/settings_service.dart';
import 'package:twist_mobile_app/src/config/environment.dart';

void main() {
  setUpAll(() {
    // Initialize environment for tests
    initializeEnvironment();
  });

  group('TwistApp', () {
    testWidgets('app should build without errors', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const TwistApp(),
        ),
      );

      // App should render
      expect(find.byType(MaterialApp), findsOneWidget);
    });
  });
}
