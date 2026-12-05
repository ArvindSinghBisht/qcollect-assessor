# Dependency resolution fix

## Error fixed

The previous `geolocator: ^14.0.3` constraint selected geolocator 14.0.3. Its transitive `geolocator_linux` dependency pulls `package_info_plus` 10.x, which requires `win32` 6.x. `file_picker` 11.0.2 requires `win32` 5.x, so Pub could not resolve the graph.

## Applied changes

- Pinned `geolocator: 14.0.2` exactly.
- Pinned `file_picker: 11.0.2` exactly.
- Added `--no-pub` to the platform bootstrap command so `flutter create` does not attempt dependency resolution before the project wrapper is restored.

## Windows commands

```bat
tool\bootstrap_platforms.bat
flutter clean
if exist pubspec.lock del pubspec.lock
flutter pub get
flutter analyze
flutter test
```
