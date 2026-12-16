# Music at Sunset — Android

Offline Android build of the opening playable chapter, based on the supplied 97-page scenario.

## Build
GitHub Actions workflow: **Build Music at Sunset APK**. It builds a debug APK and publishes it as an artifact named `Music-at-Sunset-Android-APK`.

Minimum Android: 6.0 (API 23). Target SDK: 35.

## Install
Download the APK artifact ZIP from the workflow run, extract `app-debug.apk`, and install it on Android. You may need to allow installation from your browser/file manager.

The current playable implementation follows the scenario pages 1–24: intro, Sasha's room, kitchen, packing, train sequence, university search, Veronica's lost stick, contacts, meeting Eni, and the cafe conversation. Later pages are not yet implemented.
