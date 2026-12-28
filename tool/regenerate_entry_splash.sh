#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test --no-pub tool/generate_entry_splash_test.dart
dart run flutter_native_splash:create
python3 - <<'PY'
from pathlib import Path
# Keep the Android window orange between the system launch and Flutter frame.
for name in ['values','values-night','values-v31','values-night-v31']:
    path=Path('android/app/src/main/res')/name/'styles.xml'
    text=path.read_text().replace('?android:colorBackground','@drawable/launch_background')
    path.write_text(text)
PY
