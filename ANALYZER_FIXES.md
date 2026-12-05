# Flutter Analyzer Fixes

This revision addresses the issues reported after dependency resolution.

## Errors fixed

1. Replaced `FilePicker.platform.pickFiles()` with the file_picker 11 API: `FilePicker.pickFiles()`.
2. Imported `validation_engine.dart` in `survey_logic_test.dart` so `valuePresent` resolves.
3. Corrected `valuePresent` so an empty `Map` is treated as unanswered.
4. Replaced the generated `MyApp` widget test with a QCollect-safe test.
5. Updated both bootstrap scripts to preserve the custom widget test across `flutter create`.

## Analyzer information issues fixed

1. Guarded `BuildContext` correctly after asynchronous operations in drafts and settings.
2. Replaced the nullable collection `if` with a null-aware collection element.
3. Migrated normal radio groups to `RadioGroup`.
4. Replaced matrix radios with accessible controlled radio icons so each matrix row keeps its own selection without deprecated APIs.

## Run

```powershell
flutter clean
Remove-Item .dart_tool -Recurse -Force -ErrorAction SilentlyContinue
flutter pub get
flutter analyze
flutter test
```

If the platform wrapper has not yet been generated, run this first:

```powershell
.\tool\bootstrap_platforms.bat
```
