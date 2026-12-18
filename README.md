# VB Cloud Demo v2

Flutter/Dart Android prototype for testing on TECNO POP 10. No Firebase or Supabase.

## Included
- Dashboard with a clearly labelled simulated 1 TB capacity.
- Multi-file import through Android's system file picker.
- Copies selected files into the app-private local vault.
- File list, search, rename and delete.
- Backup preference toggles persisted locally.
- About/settings information.

## Build an APK
The GitHub Actions workflow **Build VB Cloud Android APK** builds a release APK automatically on pushes to `main` or by manual dispatch.

After a successful run, open the workflow run in GitHub Actions and download artifact:
`vb-cloud-demo-v2-apk`

## Local build
```bash
flutter pub get
flutter analyze
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`

## Important limitations
This is an offline demo. Imported files are copied into this app's private storage. The 1 TB figure is illustrative; there is no remote cloud capacity, account, upload, download, or automatic background backup. The app does not replace Android internal storage. Android's system picker grants access only to files the user selects. Export important files before uninstalling or clearing app data.
