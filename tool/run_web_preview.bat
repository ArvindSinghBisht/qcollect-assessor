@echo off
setlocal
cd /d "%~dp0\.."

if not exist E:\Temp mkdir E:\Temp
set TEMP=E:\Temp
set TMP=E:\Temp

echo Starting QCollect web preview on http://localhost:3000
echo Backend must be running on http://127.0.0.1:8080
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://127.0.0.1:8080
endlocal
