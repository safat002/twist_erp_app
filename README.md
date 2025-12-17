# Twist ERP Mobile App

A production-ready Flutter mobile application for document capture and processing, integrated with Twist ERP backend.

## Features

- QR code scanning for session management
- Document capture with camera
- Multi-page document upload with checksum verification
- Real-time extraction status tracking
- Secure authentication with token refresh
- Offline support with request queue
- Crash reporting via Sentry
- Analytics via Firebase

## Getting Started

### Prerequisites

- Flutter SDK 3.16.0 or higher
- Dart SDK 3.2.0 or higher
- Android Studio / Xcode
- Firebase account (for analytics/crashlytics)
- Sentry account (for error tracking)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-org/twist_mobile_app.git
   cd twist_mobile_app/app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
   - Download `google-services.json` (Android) and place in `android/app/`
   - Download `GoogleService-Info.plist` (iOS) and place in `ios/Runner/`

4. **Configure Sentry** (Optional)
   - Create a Sentry project at [sentry.io](https://sentry.io)
   - Update the DSN in `lib/src/config/environment.dart`

5. **Run the app**
   ```bash
   # Development
   flutter run --dart-define=APP_ENV=dev

   # Production
   flutter run --release --dart-define=APP_ENV=production
   ```

## Project Structure

```
app/
├── lib/
│   ├── main.dart                 # App entry point
│   └── src/
│       ├── api/                  # API client and networking
│       ├── config/               # Environment and router config
│       ├── features/             # Feature screens
│       │   ├── auth/             # Login screen
│       │   ├── capture/          # QR scanner and capture
│       │   ├── settings/         # Settings screen
│       │   ├── splash/           # Splash screen
│       │   └── upload/           # Upload status
│       ├── models/               # Data models
│       ├── services/             # Business logic services
│       ├── storage/              # Secure storage
│       ├── theme/                # App theme
│       ├── utils/                # Utilities
│       └── widgets/              # Reusable widgets
├── test/                         # Unit and widget tests
├── integration_test/             # Integration tests
├── android/                      # Android platform code
└── ios/                          # iOS platform code
```

## Configuration

### Environment Variables

The app supports three environments: `dev`, `staging`, and `production`.

Set the environment at build time:
```bash
flutter run --dart-define=APP_ENV=production
```

### API Configuration

Users can configure the API endpoint in the Settings screen, or you can set defaults in `lib/src/config/environment.dart`.

## Building for Release

### Android

```bash
# APK
flutter build apk --release --dart-define=APP_ENV=production

# App Bundle (for Play Store)
flutter build appbundle --release --dart-define=APP_ENV=production
```

### iOS

```bash
# Build (requires valid signing)
flutter build ios --release --dart-define=APP_ENV=production

# Archive for App Store
flutter build ipa --release --dart-define=APP_ENV=production
```

## Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Generate mocks (after adding new mocks)
flutter pub run build_runner build
```

## CI/CD

The project includes a GitHub Actions workflow (`.github/workflows/flutter.yml`) that:

- Runs code analysis and formatting checks
- Executes all tests
- Builds Android APK/AAB
- Builds iOS (no codesign)
- Uploads build artifacts

## Architecture

The app follows Clean Architecture principles with Riverpod for state management:

- **Presentation Layer**: Screens and widgets
- **Domain Layer**: Services and business logic
- **Data Layer**: API client and storage

### State Management

Uses Riverpod with StateNotifier pattern:
- `authControllerProvider` - Authentication state
- `captureControllerProvider` - Document capture state
- `settingsProvider` - App settings

### Key Services

| Service | Description |
|---------|-------------|
| `ApiClient` | HTTP client with auth interceptor |
| `AuthController` | Authentication flow management |
| `CaptureController` | Document capture and upload |
| `SettingsController` | App configuration |
| `LoggingService` | Centralized logging with Sentry |
| `AnalyticsService` | Firebase Analytics |
| `ConnectivityService` | Network monitoring |
| `PermissionService` | Runtime permissions |
| `TokenService` | Token refresh logic |

## Security

- Secure token storage using Flutter Secure Storage
- API key support for additional authentication
- Automatic token refresh on 401 responses
- SSL certificate pinning (configurable)
- ProGuard rules for Android release builds

## Troubleshooting

### Firebase build fails
Ensure `google-services.json` and `GoogleService-Info.plist` are in the correct locations.

### Permission denied errors
Check that all permissions are declared in `AndroidManifest.xml` and `Info.plist`.

### iOS build fails
Run `cd ios && pod install --repo-update` to update CocoaPods.

## Post-Setup Checklist

- [ ] Add `google-services.json` to `app/android/app/`
- [ ] Add `GoogleService-Info.plist` to `app/ios/Runner/`
- [ ] Update Sentry DSN in environment config (or leave placeholder)
- [ ] Configure release signing keys
- [ ] Update app icons and splash screen
- [ ] Test on physical devices

## License

Proprietary - Twist ERP

## Support

For issues and feature requests, please contact the development team.
