# Bonde Mobile

Flutter app for Android and iOS. Install Flutter and run `flutter pub get` first.

## Build and run

Run `bash bonde.sh` from this directory or the parent Bonde workspace to open
the same interactive menu. Choose Android APK/AppBundle, iOS device app, iOS IPA,
or iOS simulator, then select the flavor and build type when prompted.
From the parent workspace, `bash bonde.sh build:ipa mobile prod` also runs a
build directly. The parent-workspace launcher is versioned in this repository as
`scripts/workspace-bonde.sh`; install or update it from the mobile directory with
`cp scripts/workspace-bonde.sh ../bonde.sh`.
Both platforms receive the same public backend URL:
`https://api.usebonde.com/api`. The Android native flavor and Dart configuration
receive identical values. These are backend destinations, not payment-mode
switches: sandbox/live payment credentials remain on the backend.

```bash
# Android
./bonde.sh build:apk prod
./bonde.sh build:appbundle prod

# iOS on macOS with Xcode
./bonde.sh build:ios-simulator dev
./bonde.sh build:ios dev --debug --no-codesign
./bonde.sh build:ipa prod

# Run on a connected phone or simulator; see flutter devices for its ID
./bonde.sh run dev -d <device-id>

# Inspect a command without building (also works on Linux)
./bonde.sh build:ipa prod --dry-run

# Explicit alternative backend for local development
API_URL=http://192.168.1.10:3001/api ./bonde.sh run dev -d <device-id>
```

`API_URL` must include `/api`; production builds require HTTPS. Optional public
`SOCKET_URL` and `SUPABASE_URL` environment variables are passed as Dart defines.
The helper sets `APP_ENV` from the selected flavor and creates a public-only
`.env` asset if it is missing from a fresh checkout. Existing `.env` files are
preserved; the selected API URL is passed explicitly at build time. Never pass payment provider
secrets to a mobile build. `./bonde.sh --help` lists all supported commands.

## iOS setup and signing

The shared Xcode schemes `dev` and `prod` have corresponding Debug, Profile and
Release configurations. The minimum iOS deployment target is 15.0, matching the
installed Firebase SDK. Swift Package Manager remains enabled; the Podfile also
maps all flavor configurations for plugins requiring CocoaPods.

On a Mac:

1. Install Xcode, its command-line tools, iOS platform support, and CocoaPods for
   plugins that require it. Run `flutter doctor -v` and `flutter pub get`.
2. Open `ios/Runner.xcworkspace`, select Runner → Signing & Capabilities, and
   select your Apple development team. Register `com.bonde` with Apple and enable
   Push Notifications for that identifier. Use the matching signing profiles.
3. Build the simulator app, or use `./bonde.sh build:ipa prod` for a signed archive
   and IPA. Apple signing credentials and provisioning must be configured on
   that Mac. No signing identity is checked into this repository.

Both iOS schemes intentionally retain the existing `com.bonde` bundle identifier
and matching Firebase application. Installing one replaces the other. A separate
installable development app requires registering `com.bonde.dev` with Apple and
Firebase and supplying its matching Firebase options first. The checked-in APNs entitlement remains the development value; Xcode signing
and distribution export must use the appropriate Apple provisioning profile.
Ensure the matching APNs key/certificate is configured in Firebase for push delivery.

Typical outputs: Android APKs in `build/app/outputs/flutter-apk/`, iOS device app
in `build/ios/iphoneos/`, simulator app in `build/ios/iphonesimulator/`, archive in
`build/ios/archive/`, and IPA in `build/ios/ipa/`. Simulator apps and unsigned device
apps cannot be uploaded to TestFlight. This Linux workspace cannot compile,
sign, or run an iOS binary; final Xcode/device verification must run on macOS.

See Flutter's [iOS build guide](https://docs.flutter.dev/deployment/ios) and
[flavor setup](https://docs.flutter.dev/deployment/flavors-ios).

## App icons

`assets/icons/app-icon.png` is the exact supplied Bonde artwork, shared by both
platforms. `flutter_launcher_icons` generates the Android density assets,
adaptive launcher icon, and iOS AppIcon catalog. The cream background is
`#FFF8DC`, with extra inset for Android launcher masks. iOS icons are opaque.
Regenerate the committed native assets after changing the source:

```bash
./bonde.sh icons
```

The in-app navbar icon and splash artwork have separate assets.

## Validation

```bash
bash -n bonde.sh
node --test scripts/mobile-build.test.mjs
flutter analyze
flutter test test/core/config/app_config_test.dart
```
