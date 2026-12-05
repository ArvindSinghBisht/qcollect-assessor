# QCollect Assessor

Flutter mobile/web client for QCollect accessors (field assessors). Sign in with the same account used on the Accessor panel.

## API

Default backend:

```text
https://qcollect-backend.onrender.com
```

Override at build/run time:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=https://qcollect-backend.onrender.com
flutter build web --dart-define=API_BASE_URL=https://qcollect-backend.onrender.com --base-href /qcollect-assessor/
```

Config lives in `lib/src/core/config.dart` (`AppConfig.apiBaseUrl`).

## Hosted web app

Public Cloudflare Worker (current):

```text
https://qcollect-assessor.iaa-agrivoltaics.workers.dev
```

The Worker serves the Flutter web build and proxies API calls to
`https://qcollect-backend.onrender.com` (same-origin for the browser).

GitHub Pages (when this repo is on GitHub and Pages is enabled):

```text
https://arvindsinghbisht.github.io/qcollect-assessor/
```

Related services:

- Backend: https://qcollect-backend.onrender.com
- Accessor web panel: https://qcollect-frontend.onrender.com

## Local run

```bash
flutter pub get
flutter run -d web-server --web-hostname=127.0.0.1 --web-port=3000 \
  --dart-define=API_BASE_URL=https://qcollect-backend.onrender.com
```

Port `3000` matches the backend CORS allow-list for local previews.

## Android APK

See `CLOUD_APK_BUILD.md`. Set repository variable `API_BASE_URL` to the Render backend for non-localhost builds.

## Mapping notes

See the tables in `API_MAPPING.md` and `ARCHITECTURE.md` for endpoint coverage versus the Accessor web panel.

## Accessor panel → Flutter mapping

| Existing workflow | Backend call used in Flutter | Flutter implementation |
|---|---|---|
| Login | `POST /auth/login` | `AuthService.login` |
| Select assessor project | Login `projects[]` | `ProjectSelectionScreen` + `AppState.selectProject` |
| Attach active project | `X-Project-Id` | `ApiClient` interceptor |
| Assigned forms | `GET /mobile/forms` | `FormsService.getAssignedForms` |
| Published form | `GET /mobile/forms/{formId}` | `FormsService.getSurvey` |
| Start response | `POST /submissions/forms/{formId}` | `SubmissionService.createSubmission` |
| Save answers | `POST /submissions/{id}/answers` | `SubmissionService.saveAnswers` |
| Upload evidence | `POST /submissions/{id}/photos` | `SubmissionService.uploadMedia` |
| Final submit | `POST /submissions/{id}/submit` | `SubmissionService.submit` |
| My responses | `GET /submissions/my` | `SubmissionsScreen` |
| Response detail | `/submissions/{id}`, `/survey`, `/photos` | `SubmissionDetailScreen` |
| Notifications | `/notifications/**` | `NotificationsScreen` |
| Profile | `/profile/**` | `SettingsScreen` |
