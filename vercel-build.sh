#!/usr/bin/env bash
set -euo pipefail

# Install Flutter stable SDK in Vercel build environment if not already present
if ! command -v flutter >/dev/null 2>&1; then
  FLUTTER_HOME="${HOME}/flutter"
  if [ ! -d "${FLUTTER_HOME}" ]; then
    echo "Installing Flutter stable SDK..."
    git clone https://github.com/flutter/flutter.git --depth 1 -b stable "${FLUTTER_HOME}"
  fi
  export PATH="${FLUTTER_HOME}/bin:${PATH}"
fi

flutter --version
flutter config --enable-web --no-analytics
flutter pub get

if [ -n "${API_BASE_URL:-}" ]; then
  echo "Building Flutter Web with explicit API_BASE_URL=${API_BASE_URL}"
  flutter build web \
    --release \
    --base-href "/" \
    --dart-define="API_BASE_URL=${API_BASE_URL}"
else
  echo "Building Flutter Web with automatic local/live API URL detection"
  flutter build web \
    --release \
    --base-href "/"
fi
