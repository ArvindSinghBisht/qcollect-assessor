# Architecture

```text
lib/
├── main.dart
└── src/
    ├── app.dart                    Root authentication/project gate
    ├── core/
    │   ├── api_client.dart         Dio, JWT, X-Project-Id, ApiResponse unwrap
    │   ├── app_state.dart          Session and project state
    │   ├── config.dart             API environment
    │   ├── local_database.dart     SQLite cache and queue
    │   ├── models.dart             Backend/local models
    │   ├── services.dart           API and sync services
    │   └── theme.dart
    ├── screens/
    │   ├── login_screen.dart
    │   ├── project_selection_screen.dart
    │   ├── home_shell.dart
    │   ├── forms_screen.dart
    │   ├── form_fill_screen.dart
    │   ├── drafts_screen.dart
    │   ├── submissions_screen.dart
    │   ├── submission_detail_screen.dart
    │   ├── notifications_screen.dart
    │   └── settings_screen.dart
    ├── survey/
    │   ├── survey_models.dart
    │   ├── logic_engine.dart
    │   └── validation_engine.dart
    └── widgets/
        ├── common.dart
        └── survey_field_widget.dart
```

## Trust boundaries

- The Flutter UI never treats the displayed project role as authorization.
- The JWT identifies the user and tenant.
- `X-Project-Id` identifies the selected project context.
- The backend must verify active project membership and the `ACCESSOR` role for protected assessor actions.
- Local SQLite is an offline convenience store, not a source of server authority.

## Sync idempotency limitation

The current backend does not expose a mobile-generated idempotency key. If connectivity drops after the server creates a submission but before the response reaches the phone, a retry could theoretically create another draft. A production-hardening enhancement is to add a client-generated `clientSubmissionId` with a unique database constraint. The supplied app persists the returned server submission ID immediately, which protects normal retry cases after a successful response.
