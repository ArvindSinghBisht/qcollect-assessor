# Source Validation Report

Validation performed on the delivered source package:

- 24 Dart source files checked
- 5,389 Dart source lines
- all `package:qcollect_assessor/...` imports resolved to existing files
- balanced Dart delimiters checked after stripping comments and string literals
- Android manifest and resource XML parsed successfully
- iOS `Info.plist` parsed successfully
- `pubspec.yaml` parsed successfully
- API service route families matched against the uploaded Spring Boot controllers
- unit tests supplied for project-role filtering, survey logic and field validation

## Environment limitation

The execution environment used to prepare this package did not contain the Flutter SDK, Android SDK or Xcode. Therefore `flutter pub get`, `flutter analyze`, `flutter test` and APK compilation could not be executed here. Run the following on a Flutter development machine:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

The included `tool/source_check.py` can also be run independently:

```bash
python tool/source_check.py
```
