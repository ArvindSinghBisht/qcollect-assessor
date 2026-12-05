#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BACKUP="$(mktemp -d)"
cp -R "$ROOT/android" "$BACKUP/android"
if [ -f "$ROOT/ios/Runner/Info.plist" ]; then
  mkdir -p "$BACKUP/ios/Runner"
  cp "$ROOT/ios/Runner/Info.plist" "$BACKUP/ios/Runner/Info.plist"
fi
if [ -f "$ROOT/test/widget_test.dart" ]; then
  mkdir -p "$BACKUP/test"
  cp "$ROOT/test/widget_test.dart" "$BACKUP/test/widget_test.dart"
fi
cd "$ROOT"
flutter create . --no-pub --org com.qcollect --project-name qcollect_assessor --platforms=android,ios
for file in gradlew gradlew.bat; do
  [ -f "$ROOT/android/$file" ] && cp "$ROOT/android/$file" "$BACKUP/android/$file"
done
if [ -f "$ROOT/android/gradle/wrapper/gradle-wrapper.jar" ]; then
  cp "$ROOT/android/gradle/wrapper/gradle-wrapper.jar" "$BACKUP/android/gradle/wrapper/gradle-wrapper.jar"
fi
rm -rf "$ROOT/android"
cp -R "$BACKUP/android" "$ROOT/android"
if [ -f "$BACKUP/ios/Runner/Info.plist" ]; then
  cp "$BACKUP/ios/Runner/Info.plist" "$ROOT/ios/Runner/Info.plist"
fi
if [ -f "$BACKUP/test/widget_test.dart" ]; then
  cp "$BACKUP/test/widget_test.dart" "$ROOT/test/widget_test.dart"
fi
rm -rf "$BACKUP"
flutter pub get
printf '\nPlatform wrapper files generated and QCollect permissions restored.\n'
