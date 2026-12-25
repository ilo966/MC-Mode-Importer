# MC Mode Importer

A Flutter app for organizing Minecraft Java and Bedrock content on Android and Windows.

## MVP features
- Import `.jar`, `.zip`, `.mcaddon`, `.mcpack`, `.mcworld`, and `.mctemplate` files.
- Keep imported files in an in-app library.
- Filter known Java and Bedrock formats and remove files.
- GitHub Actions builds Android APK and Windows release artifacts.

## Important
This first version stores files in the app's private library. It does not yet install content into Minecraft's game folders. Direct installation needs platform-specific handling and permission flows, which will be added next.

## Build
Install Flutter, then run `flutter pub get` and `flutter run`.
For Android use `flutter build apk --release`; for Windows use `flutter build windows --release`.
