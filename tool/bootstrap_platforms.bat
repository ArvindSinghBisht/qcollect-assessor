@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0\.."
set "BACKUP=%TEMP%\qcollect_platform_backup_%RANDOM%"
mkdir "%BACKUP%" >nul 2>&1
xcopy "android" "%BACKUP%\android\" /E /I /Q /Y >nul
if exist "ios\Runner\Info.plist" (
  mkdir "%BACKUP%\ios\Runner" >nul 2>&1
  copy /Y "ios\Runner\Info.plist" "%BACKUP%\ios\Runner\Info.plist" >nul
)
if exist "test\widget_test.dart" (
  mkdir "%BACKUP%\test" >nul 2>&1
  copy /Y "test\widget_test.dart" "%BACKUP%\test\widget_test.dart" >nul
)
flutter create . --no-pub --org com.qcollect --project-name qcollect_assessor --platforms=android,ios
if errorlevel 1 exit /b 1
if exist "android\gradlew" copy /Y "android\gradlew" "%BACKUP%\android\gradlew" >nul
if exist "android\gradlew.bat" copy /Y "android\gradlew.bat" "%BACKUP%\android\gradlew.bat" >nul
if exist "android\gradle\wrapper\gradle-wrapper.jar" copy /Y "android\gradle\wrapper\gradle-wrapper.jar" "%BACKUP%\android\gradle\wrapper\gradle-wrapper.jar" >nul
rmdir /S /Q "android"
xcopy "%BACKUP%\android" "android\" /E /I /Q /Y >nul
if exist "%BACKUP%\ios\Runner\Info.plist" copy /Y "%BACKUP%\ios\Runner\Info.plist" "ios\Runner\Info.plist" >nul
if exist "%BACKUP%\test\widget_test.dart" copy /Y "%BACKUP%\test\widget_test.dart" "test\widget_test.dart" >nul
rmdir /S /Q "%BACKUP%"
flutter pub get
if errorlevel 1 exit /b 1
echo.
echo Platform wrapper files generated and QCollect permissions restored.
endlocal
