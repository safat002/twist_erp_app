#!/usr/bin/env bash
# Simple build helper for CI/local
set -euo pipefail
flutter pub get
flutter analyze
flutter test
