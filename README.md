# VB Cloud Demo v2

A local-first Flutter Android prototype. No Firebase or Supabase is configured.

## Implemented
- Dashboard with the planned 1 TB account allocation clearly marked as simulated.
- Multi-file import using Android's system document picker.
- Files copied into an app-private persistent vault.
- Root-level folder creation, rename and deletion (folder deletion is recursive).
- File search and basic file categories.
- Backup preference toggles stored using SharedPreferences.
- Android device total and available storage via a Kotlin platform channel.
- Optional button to open Android's all-files-access settings on Android 11+.
- Settings and explicit demo limitations.

## Not implemented in Demo v2
- Real cloud storage, accounts, 1 TB enforcement, uploads/downloads to a server.
- Automatic/background backup or Wi-Fi state detection.
- Restoring from a remote cloud account.
- Browsing nested folders in the app UI.
- Opening files inside the app.
- Authentication.

## Build
Install Flutter SDK and Android Studio/Android SDK. From this directory:

```bash
flutter create --platforms=android --org com.vbcloud .
flutter pub get
flutter analyze
flutter build apk --release
```

If `flutter create` reports existing Android files, keep the supplied Android files and only generate any missing Flutter platform scaffolding. The expected APK path is:

`build/app/outputs/flutter-apk/app-release.apk`

Test on the TECNO POP 10 before distribution.

## Important Android notes
- Imports use Android's Storage Access Framework through `file_picker`; the app does not request broad storage access for ordinary imports.
- The optional all-files-access button only opens Android Settings. The user makes the decision.
- `MANAGE_EXTERNAL_STORAGE` is intentionally not declared. Broad access is restricted by Android and Google Play policy; add it only if a valid distribution/use-case review supports it.
- Files in the app-private vault may be removed if the app is uninstalled or its data is cleared. Export important files before doing so.
- Backup switches are preferences only. They do not initiate backup in this prototype.
