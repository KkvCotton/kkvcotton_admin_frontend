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

API_URL="${API_BASE_URL:-http://localhost:8100/api/v1}"
echo "Building Flutter Web with API_BASE_URL=${API_URL}"

flutter build web \
  --release \
  --base-href "/" \
  --dart-define="API_BASE_URL=${API_URL}"
