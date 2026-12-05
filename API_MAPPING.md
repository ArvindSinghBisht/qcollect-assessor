# Accessor Web Panel → Flutter Mapping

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
| Accessor metrics | `GET /submissions/my` + current-project form IDs | `FormsScreen` |
| Profile | `/profile/**` | `SettingsScreen` |

The app intentionally does **not** depend on `/mobile/sync`, because a backend server cannot read a local Android/iOS file path. Actual media files are uploaded with the same multipart endpoint used by the existing web panel.

## Multi-project safety note

The current backend `GET /submissions/my` and `GET /dashboard/accessor` implementations are user-scoped but not project-scoped. The Flutter app therefore filters submission history and dashboard counts by the form IDs returned for the selected project. The stronger long-term backend fix is to apply `X-Project-Id` inside those queries.
