# Build the APK without Android Studio

This project contains `.github/workflows/build-apk.yml`, which builds the Android debug APK on a GitHub-hosted Ubuntu machine. The laptop does not need Android Studio, Android SDK, NDK, or local Gradle build space.

## Build

1. Create a private GitHub repository.
2. Upload/push this project's contents to the repository root.
3. Open **Actions** in GitHub.
4. Select **Build QCollect Assessor APK**.
5. Click **Run workflow**.
6. After the workflow succeeds, open the run and download the artifact named **qcollect-assessor-debug-apk**.
7. Extract the downloaded ZIP to get `qcollect-assessor-debug.apk`.

## Backend URL

By default, the APK is compiled with:

`http://127.0.0.1:8080`

For USB testing with a backend running on the laptop, execute:

```powershell
& "E:\platform-tools-latest-windows\platform-tools\adb.exe" reverse tcp:8080 tcp:8080
```

For an APK that works without USB, create a GitHub repository variable named `API_BASE_URL` and set it to a reachable backend URL, such as an HTTPS deployment URL or the laptop's LAN address.

## Install through ADB

```powershell
& "E:\platform-tools-latest-windows\platform-tools\adb.exe" install -r "C:\path\to\qcollect-assessor-debug.apk"
```
