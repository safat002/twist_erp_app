# @mobile_app

All mobile app assets live here. Current contents:
- docs/: specifications and roadmaps (moved from mobile_app/docs).
- pp/: (placeholder) Flutter project for iOS/Android/web.
- packages/: (placeholder) shared Dart packages/modules.
- qa/: (placeholder) integration/E2E harness.

Next steps:
1) Scaffold Flutter app in pp/ (lutter create app with org/id, then apply the provided architecture from docs).
2) Add pubspec dependencies from docs/twist-flutter-code.md and wire Riverpod/Dio/auth/upload flows.
3) Set up platform configs (Android/iOS permissions for camera/storage/network, app icons, splash).
4) Implement QR claim -> capture -> upload flow per spec; follow UX principles in quickstart.md.
5) Add CI hooks (flutter test/format/analyze) and platform build scripts.
