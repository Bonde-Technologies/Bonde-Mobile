# iOS Push Notification Setup

Enables FCM delivery to iOS devices for the Bonde mobile app. The in-repo code
side is already in place (`Runner.entitlements` with `aps-environment`,
`UIBackgroundModes: [remote-notification]` in `Info.plist`, the
`UNUserNotificationCenter` delegate in `AppDelegate.swift`, and a
`DarwinInitializationSettings` in `push_service.dart`). Everything below is
Apple Developer + Firebase console work — no repo changes required.

## 1. Add the Push capability in Xcode

Xcode uses this to regenerate the provisioning profile with the APNs entitlement.

1. Open `ios/Runner.xcodeproj` in Xcode.
2. Select the **Runner** target → **Signing & Capabilities** tab.
3. Set your **Team** (requires an Apple Developer account enrolled in the program).
4. Click **+ Capability** → **Push Notifications**. Xcode provisions a profile
   that includes the APNs entitlement and picks up `Runner.entitlements`
   (currently `aps-environment = development`).

## 2. Create an APNs auth key (.p8) — preferred over a certificate

1. Go to <https://developer.apple.com/account/resources/keys> → **+**.
2. Name it (e.g. "Bonde APNs"), tick **Apple Push Notifications service (APNs)**, Save.
3. Download the `.p8` file. Note the **Key ID** and your **Team ID** — you'll
   need them in step 3.

## 3. Upload it to Firebase

1. [Firebase console](https://console.firebase.google.com) → your project →
   ⚙️ **Project settings** → **Cloud Messaging** tab.
2. In the **iOS app configuration** section: **APNs authentication key → Upload**.
3. Pick the `.p8`, enter the **Key ID** and **Team ID**.
4. Alternative: an **APNs Certificate** (`.p12`) under APNs Certificates. The
   `.p8` key is simpler and doesn't expire yearly.

## 4. Verify end-to-end

1. Build & run on a real iPhone. Simulators generally cannot enroll for APNs.
2. Accept the notification permission prompt — the device token is then
   registered to the backend (`POST /api/devices` via `PushSessionSync`).
3. In Firebase console → **Cloud Messaging → Target → send a test notification**
   to that device/token.
4. Expect:
   - **Foreground**: banner + snackbar.
   - **Background/killed**: tray notification; tapping deep-links to the
     card/transaction detail (backend sends `data: { entityType, entityId }`).

## Notes

- `Runner.entitlements` currently says `development` — correct for dev builds.
  Before shipping to the App Store/TestFlight, switch it to `production` (or let
  Xcode automatic signing's distribution profile set the environment).
- Android needs no Apple-side setup; it already delivers without these steps.