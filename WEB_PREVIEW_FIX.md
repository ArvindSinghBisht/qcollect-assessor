# Web preview fix

The previous Chrome build could show a blank white screen because `main()` waited
for `sqflite` to initialise before calling `runApp()`. `sqflite` has no browser
database implementation, so the first Flutter frame was never rendered.

This version:

- skips SQLite initialisation on web;
- uses an in-memory form/draft store for the current browser tab;
- keeps persistent SQLite unchanged on Android/iOS;
- shows a visible startup error screen instead of a silent white page;
- includes the web platform files;
- includes `tool/run_web_preview.bat`, which uses port 3000 so the current backend
  CORS configuration accepts the browser origin.

Web preview limitations:

- browser drafts are temporary and disappear when the tab closes;
- native SQLite/offline behaviour must be tested on Android;
- native camera/file persistence and final APK behaviour must be tested on Android.
