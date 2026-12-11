# Android export and physical-device testing

**Status: not tested.** The included `export_presets.cfg` is a starting configuration, not evidence that Android export or device installation works. The intended editor baseline is standard Godot **4.4.1 stable** with matching export templates. For current details, consult the [Godot 4.4 Android export guide](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_android.html). Google Play requirements change: check current target API, packaging and signing rules separately before any release.

## Toolchain

1. Install Godot 4.4.1 stable. In Godot, choose **Editor → Manage Export Templates**, download/install templates for that exact editor version, and confirm they are installed.
2. Install **OpenJDK 17** and an Android SDK. Godot 4.4's Android guide specifies Android SDK Platform-Tools 34.0.0 or later, Build-Tools 34.0.0, Platform 34, Command-line Tools (latest), CMake 3.10.2.4988404 and NDK 23.2.8568313. Android Studio's SDK Manager can install them. Follow the linked guide if requirements differ for your selected Godot version.
3. In **Editor → Editor Settings → Export → Android**, set **Java SDK Path** to the JDK installation and **Android SDK Path** to the SDK installation. Confirm the preset has no missing-tool or template errors.
4. On a physical Android device, enable developer options and USB debugging, connect it over USB and approve the debugging prompt. Run `adb devices` from the SDK platform-tools directory and confirm the device is listed as `device`.

## Debug APK and installation

1. Open `stormblade-3d/project.godot`, then choose **Project → Export** and select **Android (debug setup required)**. The preset uses `studio.picksaw.stormblade3d.prototype` as a provisional package name; change it if it conflicts with another app.
2. If prompted, configure a debug keystore in the Android editor settings or export preset. Keep keystores and passwords outside the repository. Export an APK with **Export With Debug** enabled to a location outside the repository, or use Godot's one-click Android deployment after the device is recognized.
3. For manual installation, run `adb install -r /path/to/the/debug.apk` and launch the app on the device. If an app with the same package ID is already installed with a different signing key, Android will reject the installation. Do not uninstall an existing app without first checking whether its data needs to be preserved.
4. Run the app with network connectivity disabled. Check movement, simultaneous touches, release/cancellation, both cameras, pause/resume, safe areas, rotation behavior, and background/foreground transitions. Check performance and heat during sustained play.
5. Record the Godot version, device model, Android version, renderer, observed frame rate/frame time, test duration, errors and screenshots. Capture both cameras with the player at a comparable gameplay scale for review.

A release build is a separate task: it requires a suitable unique package ID, release signing and an AAB for Google Play, along with current Android/Play compliance checks. Do not commit keystores, credentials or exported builds. The preset and version named here have not yet been proven against current store requirements.
