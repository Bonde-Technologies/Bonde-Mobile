# Bonde-Mobile — Flutter Setup & Tracking Document

> **Owner**: Bonde Engineering
> **Created**: 2026-09-15
> **Status**: 🟢 In Execution
> **App**: Bonde — dark-themed fintech wallet app (Android + iOS)
> **Brand**: `#FF4B00` (vibrant orange)
> **State Management**: Bloc/Cubit

---

## 1. Project Context

**Monorepo layout** (`/home/pappy-coder/Projects/bonde`)

| Repo | Stack | Role |
|------|-------|------|
| `Bonde-Backend` | NestJS 12, Supabase Auth BFF, Prisma 7 + PostgreSQL, Redis, Sudo and Flutterwave | REST API serving admin + mobile |
| `Bonde-Admin` | (TBD) | Admin dashboard |
| `Bonde-Mobile` | **Bonde** — Flutter 3.44.1 / Dart 3.12.1 | This project |

**App identity**

| Field | Value |
|---|---|
| App name (display) | **Bonde** |
| Dart package name | `bonde` |
| Android applicationId | `com.bonde` |
| iOS Bundle ID | `com.bonde` |
| Dev flavor suffix | `.dev` (e.g. `com.bonde.dev`) |
| Play/App Store listing | Bonde |

**Backend integration contract that drives the mobile app:**
- **Auth**: Supabase JWT Bearer access tokens (verified server-side via JWKS). BFF endpoints under `/api/auth` — mobile never holds the service-role key.
- **Auth endpoints**: `register`, `verify-email`, `resend-verification-otp`, `login`, `refresh`, `forgot-password`, `verify-reset-otp`, `reset-password`, `me`.
- **Error contract**: uniform `{ statusCode, message }` shape for **400 / 401 / 403 / 404 / 409 / 503**.
- **Pagination envelope**: `{ items, total, page, pageSize, totalPages }` (pageSize ≤ 100, default 20).
- **Money**: all `Decimal` fields serialize as **fixed 2-decimal strings** (`"2500.00"`) — mobile must parse/format, never `double` arithmetic.
- **OTP**: 4-digit, SHA-256 hashed server-side, 5-min TTL, single-use. Responses never include the code.
- **Storage**: signed URLs — `POST /api/storage/upload-url` (PUT), `GET /api/storage/signed-url`.
- **In-app notifications**: mobile feed from `/api/notifications`; notification `metadata` carries `{ action, entityType, entityId }` for client routing/deep-links.
- **Chats**: currently **REST-only** (`/api/chats`, `/api/chats/:id/messages`). Real-time socket is a future backend feature — mobile abstraction must be ready.

> **Open item**: verify `/api/auth/login` + `/api/auth/refresh` response shapes from Swagger (`GET /api/docs-json`) during Phase 8 so the token refresh interceptor matches exactly.

---

## 2. Locked Decisions

- ✅ **Platforms**: Android + iOS
- ✅ **Bundle ID**: `com.bonde`
- ✅ **Push notifications**: Create a **new Firebase project** → FCM + Crashlytics
- ✅ **Chat**: REST first (matches backend); `SocketCubit` abstraction designed for later WebSocket drop-in
- ✅ **Biometrics**: Included — `local_auth` unlock + device key sync to `/api/biometric-devices`
- ✅ **State management**: Bloc/Cubit (`flutter_bloc` ^9.x)
- ✅ **Theme**: Dark-only theme, brand primary `#FF4B00`
- ✅ **DI**: `get_it` + `injectable`
- ✅ **Models**: `freezed` + `json_serializable`
- ✅ **Routing**: `go_router` (official, declarative)

---

## 3. Tooling & Prerequisites (Phase 0)

| Tool | Status | Purpose |
|------|--------|---------|
| Flutter 3.44.1 / Dart 3.12.1 | ✅ Installed | SDK |
| Android Studio + SDK 34+ | ⬜ Verify | Android builds |
| Xcode (macOS) | ⬜ (if on macOS) | iOS builds |
| `flutterfire_cli` | ⬜ `dart pub global activate flutterfire_cli` | Firebase wiring |
| VS Code extensions | ⬜ | Bloc, Dart/Flutter, json-to-dart, Gen-LSP (freezed) |
| `fvm` (optional) | ⬜ | Pin Flutter version |
| Firebase account access | ⬜ **User action** | Required Phase 12 |

---

## 4. Scaffold & Folder Structure (Phase 1)

**Create project** (inside existing `Bonde-Mobile`):
```
flutter create . --org com --project-name bonde --platforms=android,ios
```

**Feature-first clean architecture:**

```
lib/
├── main.dart                      # bootstrap: DI, env, runApp
├── app.dart                       # MaterialApp.router, theme, observers
├── core/
│   ├── config/                    # AppConfig, env keys, flavors
│   ├── constants/                 # endpoints, storage keys, regex, error codes
│   ├── di/                        # get_it + injectable (di.dart, di.config.dart)
│   ├── errors/                    # ApiFailure, Failure mapper
│   ├── network/                   # dio client + interceptors (auth/refresh/log/error/retry)
│   ├── router/                    # go_router + guards
│   ├── theme/                     # palette, dark theme, text theme
│   ├── storage/                   # secure storage, prefs, offline cache
│   ├── services/                  # session, connectivity, notification, socket, ui_feedback
│   ├── utils/                     # money, validators, extensions, formatting
│   └── widgets/                   # shared buttons, toasts, dialogs, appbars, skeletons
└── features/
    ├── auth/                      # splash/login/register/verify/forgot/reset + AuthBloc
    ├── onboarding/
    ├── home/
    ├── wallet/                    # account + wallet + deposit
    ├── cards/
    ├── transactions/              # + approvals + thresholds
    ├── chat/
    ├── notifications/
    ├── profile/
    └── settings/
```

Each feature = `presentation/` (bloc, screens, widgets) · `domain/` (entities, repo contracts, usecases) · `data/` (datasources, models, repo impl).

---

## 5. Dependency Injection (Phase 2)

| Package | Version | Type |
|---------|---------|------|
| `get_it` | ^9.2.x | runtime |
| `injectable` | ^2.6.x | runtime |
| `injectable_generator` | latest | dev |
| `build_runner` | latest | dev |

- `lib/core/di/di.dart`: `@injectableInit void configureDependencies() => $initGetIt(getIt);`
- Services → `@lazySingleton`; Blocs → `@injectable` (created per-feature via factory where needed)
- Regenerate: `dart run build_runner build --delete-conflicting-outputs`

---

## 6. Environment Config & Flavors (Phase 3)

| Package | Purpose |
|---------|---------|
| `flutter_dotenv` ^6.0.x | `.env` asset (non-secret config only) |
| `String.fromEnvironment` / `--dart-define` | build-time overrides |
| Android `productFlavors` + iOS Schemes | `dev`, `prod` |

**Config contract (`core/config/app_config.dart`):** `apiBaseUrl`, `supabaseUrl`, `socketUrl`, `buildFlavor`, `appName`, `appId`.
Merge priority: Android per-flavor `BuildConfig` (via the `bonde/flavor_config` MethodChannel) → `--dart-define` → `.env` → defaults.
`socketUrl` is currently unread by any feature — the backend exposes no WebSocket gateway, so it stays empty.

**Runbook:**
```
flutter run --flavor dev
flutter run --flavor prod
```

Android reads the API host from per-flavor `BuildConfig` before Dart defines or `.env`.
Set the shell environment variable `API_URL` when building or running against the main API:

```sh
API_URL=https://api.usebonde.com/api flutter build apk --debug --flavor dev
API_URL=https://api.usebonde.com/api flutter run --flavor dev
```

`--dart-define=API_URL=...` and a main URL in `.env` do not override Android's
`BuildConfig`. Without `API_URL`, dev defaults to `http://10.0.2.2:3001/api`
(or `bonde.devApiUrl` in local properties); prod requires an explicit production
URL. Check generated `BuildConfig.API_URL` and the actual request URL before live tests.

For supervised emulator QA, add `--dart-define=BONDE_TEST_DISABLE_APP_LOCK=true`
to a **dev debug** build to skip session unlock and inactivity/background locking.
Login and server-verified transaction passcodes remain required. Release builds and
the prod flavor ignore this override. Omit the define and rebuild to restore the
normal lock behavior; account security preferences are not changed.

**Running on a physical device:** `10.0.2.2` only exists inside the emulator, so a dev
build pointed at it fails with `Connection refused` on real hardware. Either use the
zero-config tunnel (works over USB, re-run it after every reconnect/reboot):

```
adb reverse tcp:3001 tcp:3001
```

...or point the build at the host's LAN address, which Android's network security
config cannot express as a subnet rule — hence the debug-only cleartext exemption in
`android/app/src/debug/res/xml/network_security_config.xml`:

```
# android/local.properties (gitignored, machine-local — then rebuild)
bonde.devApiUrl=http://192.168.18.12:3001/api
```

`BuildConfig` is compile-time, so either route needs a full rebuild, not a hot reload.

**Android (done):** `productFlavors` `dev`/`prod` in `android/app/build.gradle.kts`. Suffixes: `.dev` / none (`com.bonde`). Release build minified + shrunk (proguard-rules.pro). Flavor build: `flutter build apk --debug --flavor dev`.

There is no staging server, so no `stage` flavor exists. The flavor was removed along with its `bonde.sh` menu entry and its `com.bonde.stage` entry in `google-services.json` rather than left pointing at a host that does not exist.

**iOS schemes (macOS-only step ⬜):** Xcode is required to add build configurations + schemes; cannot be done from Linux without corrupting the pbxproj. Steps when a Mac is available:
1. In Xcode `Runner` target → Info → Configurations: add `Dev`, `Prod` (duplicate Debug/Release/Profile).
2. Create schemes `Runner-Dev`, `Runner-Prod` assigned to those configs.
3. Resource row → URL Types / Info.plist vars can use `$(BUNDLE_ID_SUFFIX)`; set `PRODUCT_BUNDLE_IDENTIFIER` per config to `com.bonde` / `.dev`.
4. Run: `flutter run --flavor dev` picks the matching Xcode scheme.

**Security note:** `.env` never holds secrets (APK-extractable). Firebase creds live in `google-services.json` / `GoogleService-Info.plist`. `.env` gitignored.

---

## 7. Theme & Palette (Phase 4)

**App is dark-only.** Brand primary `#FF4B00`.

| Token | Hex | Use |
|-------|-----|-----|
| `primary` | `#FF4B00` | Brand orange — buttons, active states, highlights |
| `onPrimary` | `#FFFFFF` | Text/icons on primary |
| `primaryContainer` | `#3A1A05` | Tinted orange surface (chips, selected bg) |
| `onPrimaryContainer` | `#FFD8C7` | Text on container |
| `secondary` | `#FF7A45` | Gradients / supporting accents |
| `surface` | `#121212` | Card/screen base |
| `surfaceContainer` | `#1E1E1E` | Elevated surface, app bars |
| `surfaceContainerHigh` | `#2A2A2A` | Popups, dialogs |
| `background` | `#0D0D0D` | App background |
| `onBackground`/`onSurface` | `#F5F5F5` | Primary text |
| `onSurfaceVariant` | `#A8A8A8` | Secondary text, icons muted |
| `outline` / border | `#3A3A3A` | Dividers, input borders |
| `success` | `#34C77B` | Positive balances, success toasts |
| `error` | `#FF5252` | Errors, negative balances, failure toasts |
| `warning` | `#FFB74D` | Warnings |
| `info` | `#4FC3F7` | Info toasts, links |

**Setup:**
- `ThemeData(brightness: Brightness.dark, colorSchemeSeed: Color(0xFFFF4B00), useMaterial3: true)`
- Custom `ThemeExtension<AppColors>` for success/error/warning/info + semantic tokens
- `TextTheme`: `headlineLarge → bodySmall` defined once; brand font via `google_fonts` or bundled
- `ScreenUtilInit(designSize: Size(390, 844))` — iPhone 12/13 responsive baseline
- `ThemeMode.dark` locked; **no light mode** this release (toggle optionally later)

---

## 8. Shared Widgets, Toasts & Dialogs (Phase 5)

| Package | Purpose |
|---------|---------|
| `fluttertoast` ^5.0.x | Toasts |
| `ScaffoldMessenger` (built-in) | Snackbars via global `scaffoldMessengerKey` |
| `lottie` ^3.x | Loading/empty/error animations |
| `shimmer` ^2.x | Skeleton loaders (balances, cards) |
| `cached_network_image` ^3.x | Cached avatars/images |
| `flutter_screenutil` ^5.9.x | Responsive spacing/type |

**`UiFeedbackService` (core/services):** `showToast(message, type)`, `showSuccess/Error/Info/Warning`, styled snackbars w/ icons, dialogs, bottom sheets, global loading overlay, offline banner widget.
Wire `navigatorKey` + `scaffoldMessengerKey` into `MaterialApp.router`.

**Dark-theme component specs:** elevated cards, outlined inputs, brand-orange primary buttons (`FilledButton`), surfaced chips — consistent with Material 3 + palette above.

---

## 9. Storage Layer (Phase 6)

| Package | Purpose | Stores |
|---------|---------|--------|
| `flutter_secure_storage` ^11.x | Encrypted (Keychain/Keystore) | access token, refresh token, biometric key |
| `shared_preferences` ^2.5.x | Non-sensitive | theme, locale, onboarding flag, last session |
| `hive_ce_flutter` (optional) | Offline cache | chat messages, cards, txn history |
| `path_provider` ^2.x | File paths | image/file cache |

Abstract interfaces: `TokenStorage`, `PrefsStorage`, `OfflineCache` → concrete impls registered in DI.

---

## 10. API / Networking Layer (Phase 7)

| Package | Version | Purpose |
|---------|---------|---------|
| `dio` | ^5.8.x | HTTP client |
| `dio_retry` | ^3.x | Retry w/ backoff |
| `pretty_dio_logger` | ^1.4.x | Dev logging |

**Dio instance:** baseUrl from AppConfig, connect/send/receive timeouts (15–30s), JSON headers.

**Interceptors (ordered):**
1. **AuthInterceptor** — attach `Authorization: Bearer <accessToken>` (skip for public routes via a marker)
2. **TokenRefreshInterceptor** (`QueuedInterceptor`) — on 401 → **single-flight** `/api/auth/refresh`, queue concurrent requests, retry original once; refresh failure → force logout → `/login`. Uses its **own Dio** instance to avoid recursion.
3. **ErrorInterceptor** — map `DioException` + `ApiErrorDto` → typed `ApiFailure { network, timeout, server, auth, validation, unknown }`
4. **LogInterceptor** — pretty logger (dev only)

**Endpoint map (`core/constants/endpoints.dart`):**
```
POST /api/auth/register | verify-email | resend-verification-otp | login | refresh | forgot-password | verify-reset-otp | reset-password
GET  /api/auth/me
GET/PATCH /api/profile
POST /api/otp/send | /verify
GET /api/notifications · PATCH /api/notifications/:id/read · PATCH /api/notifications/read-all
GET/POST/PATCH/DELETE /api/account · /api/wallet
POST /api/wallet/deposit-account · POST /api/wallet/withdrawals
GET/POST/PATCH /api/cards · GET/PATCH /api/cards/:id · PATCH /:id/pause|resume|limit · GET /:id/transactions | /history | /merchants
POST /api/cards/:id/fund|withdraw|cancel · POST /api/cards/:id/transactions/sync
GET/POST/PATCH/DELETE /api/transactions · /api/approvals · /api/thresholds
GET/POST /api/chats · GET/POST /api/chats/:id/messages
GET/POST/PATCH/DELETE /api/biometric-devices
GET /api/audit-logs
POST /api/storage/upload-url · GET /api/storage/signed-url
```

**Money utility (`core/utils/money.dart`):** parse `"2500.00"` → immutable `Money` (int minor units); format `₦2,500.00`. Never `double` for money.

**Pagination model:** generic `PaginatedResponse<T>` matching backend envelope.

---

## 11. State Management — Bloc Architecture (Phase 8)

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_bloc` + `bloc` | ^9.x | State |
| `equatable` | ^2.x | Value equality |
| `freezed` + `freezed_annotation` | ^3.x | Immutable models/unions |
| `json_serializable` | dev | JSON codegen |

**Global blocs/cubits:**
- `SessionCubit` — `unknown / loggedOut / authenticated`; boot-time restore from secure storage
- `AuthBloc` — login/register/verify-email/refresh/logout (+ states)
- `ConnectivityCubit` — online/offline
- `NotificationCubit` — in-app feed + unread count
- `SocketCubit` — socket lifecycle (stubbed for REST phase)
- `ThemeCubit`, `LocaleCubit` — theme/language
- Global `BlocObserver` — logs transitions/events (dev), enables audit

**Freezed models (initial set):** `AuthSession`, `User`, `Profile`, `Account`, `Wallet`, `Card`, `Transaction`, `Approval`, `NotificationItem`, `Chat`, `ChatMessage`, `Threshold`, `ApiError`, `PaginatedResponse`, `Money`.

**Auth flow (backend contract):**
1. `register` → `registrationToken` → `verify-email` (OTP) completes registration; **backend auto-provisions account + wallet**
2. `login` → tokens → store access+refresh in secure storage
3. `refresh` → rotate tokens; 401 interceptor handles automatically
4. `forgot-password` → OTP → `reset-password`
5. Biometric unlock → validate → restore session from secure storage
6. `LogoutRequested` → clear secure storage → route `/login`

---

## 12. Routing (Phase 9)

| Package | Version | Purpose |
|---------|---------|---------|
| `go_router` | ^17.x | Declarative routing |
| `go_router_builder` (optional) | dev | Type-safe routes |

**Route table:**
```
/                        SplashScreen (decide from SessionCubit)
/login                   LoginScreen
/register                RegisterScreen
/verify-email            VerifyEmailScreen
/forgot-password         ForgotPasswordScreen
/reset-password          ResetPasswordScreen
/onboarding              OnboardingScreen
/app                     StatefulShellRoute (bottom nav):
    /app/home                 HomeScreen
    /app/wallet               WalletScreen
    /app/transactions         TransactionsScreen
    /app/cards                CardsScreen
    /app/chat                 ChatListScreen
    /app/profile              ProfileScreen
/app/chat/:chatId          ChatDetailScreen
/app/cards/:id             CardDetailScreen
/app/transactions/:id      TransactionDetailScreen
/app/notifications         NotificationsScreen
/app/settings              SettingsScreen
/error                     404 fallback
```

**Config:** `GoRouter(redirect: <session guard>, refreshListenable: sessionStream, routes, errorBuilder)` · deduplicated guards (unauthenticated → `/login`; authenticated visiting `/login` → `/app`) · deep links for notifications (`entityType`/`entityId`) · `CustomTransitionPage` transitions · notification tap → route to detail.

---

## 13. Network Monitoring (Phase 10)

| Package | Version | Purpose |
|---------|---------|---------|
| `connectivity_plus` | ^6.x | Interface type detection (wifi/mobile/none) |

- `ConnectivityCubit` listens to `onConnectivityChanged` → `isOnline`
- ⚠️ Per official guidance: connectivity ≠ internet. Guard all requests with timeouts + retry; optional real-reachability probe later.
- Offline banner widget + auto-dismiss on reconnect; socket auto-reconnect hook.

---

## 14. Real-Time / Socket Abstraction (Phase 11)

| Package (future phase) | Purpose |
|---------|---------|
| `web_socket_channel` ^3.x | Raw WS (if backend uses plain WS) |
| `socket_io_client` ^2.x | **If backend adopts Socket.IO** |

- Design `SocketService` interface + `SocketCubit` now: `connect/disconnect`, auth header on connect, exponential-backoff reconnect, event dispatch (`chat.message`, `transaction.update`, `card.event`).
- **Stubbed in Phase 1 setup** (REST chat). Activation gated on backend socket availability.

---

## 15. Notifications — Push + In-App (Phase 12)

> **Requires new Firebase project — user access needed before this phase.**

| Package | Version | Purpose |
|---------|---------|---------|
| `firebase_core` | latest | Core init |
| `firebase_messaging` | latest | FCM push |
| `firebase_crashlytics` | latest | Crash reporting (shared w/ Phase 14) |
| `flutter_local_notifications` | ^17.x | Foreground/local notifications |

**Setup steps:**
1. `dart pub global activate flutterfire_cli` → `flutterfire configure` (select platform apps; Android `google-services.json`, iOS APNs config)
2. Android 13+: runtime `POST_NOTIFICATIONS` permission
3. iOS: enable Push Notifications + Background Modes (Xcode)
4. Token lifecycle → send FCM token to backend for push routing
5. Foreground `onMessage` → in-app banner + optional local notification
6. `onMessageOpenedApp` / `getInitialMessage` → deep-link via router using `{entityType, entityId}`
7. In-app feed via `NotificationCubit` (`GET /api/notifications`, mark read)

---

## 16. Security & Biometrics (Phase 13)

| Package | Version | Purpose |
|---------|---------|---------|
| `local_auth` | ^2.x | FaceID / TouchID / fingerprint |
| `flutter_secure_storage` | ^11.x | Tokens, biometric key, PIN |
| `flutter_jailbreak_detection` | ^2.x | Root/jailbreak flag (warn on production builds) |
| `cryptography` | ^2.x | Optional local AES-GCM payload encryption |

**Checklist:**
- Tokens ONLY in secure storage
- Release hardening: `--obfuscate --split-debug-info`; disable cleartext in release (`usesCleartextTraffic=false`)
- Certificate pinning for production API (via custom HTTP adapter) — confirm backend cert hostname
- Biometric unlock flow: `local_auth.authenticate()` → restore session from secure storage
- Device key sync: implement `POST /api/biometric-devices` when enrolling FaceID/fingerprint device
- R8/proguard rules preserved for Firebase/GoTrue clients

---

## 17. Logging, Errors & Crash Reporting (Phase 14)

| Package | Version | Purpose |
|---------|---------|---------|
| `logger` | ^2.x | Structured dev logging |
| `firebase_crashlytics` | latest | Production crash reporting |

**Error strategy:**
- API failures → `ApiFailure` → feature handling (retry UI, toasts)
- Global `FlutterError.onError` + `PlatformDispatcher.instance.onError` + `runZonedGuarded` → Crashlytics (release) / pretty print (debug)
- Dio error interceptor logs server message + entity type
- BlocObserver feeds debug/audit log stream

---

## 18. Utilities (Phase 15)

- `money.dart` — parse/format NGN money from backend 2-decimal strings
- Validators — email, phone (+234), amount bounds, 4-digit OTP
- Extensions — `String` caps/validators, `BuildContext` shortcuts (theme/router/toast), date formatting, haptics
- `Result`/`Failure` wrappers, JSON-safe logging

---

## 19. Testing & Quality (Phase 16)

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_test` | SDK | Unit/widget |
| `mocktail` | ^1.x | Mocking |
| `bloc_test` | ^9.x | Bloc tests |
| `flutter_lints` / `very_good_analysis` | dev | Lint rules |
| `dart_code_metrics` (optional) | dev | Deep analysis |

- Unit: money parse/format, validators, token utils
- Bloc: repository mocks + state-transition assertions
- Widget: key screens, theme/toast smoke tests
- Gates: `flutter analyze` + `flutter test`

---

## 20. CI/CD (Phase 17)

- `.github/workflows/main.yml`: `flutter analyze` → `flutter test` → dev APK build on push; tagged release → signed AAB
- Optional: `firebase_app_distribution` beta + `fastlane` for store
- All secrets via GitHub Secrets — never in repo

---

## 21. Branding & Polish (Phase 18)

| Field | Value |
|-------|-------|
| Application ID | `com.bonde` |
| Display name | **Bonde** |
| App icon | `flutter_launcher_icons` (dark, brand orange) |
| Launch screen | `flutter_native_splash` (dark, brand orange) |

---

## 22. Dependency Summary (pubspec)

**Runtime**
```
flutter_bloc        bloc        equatable       freezed_annotation   json_annotation
get_it              injectable  dio             dio_retry            pretty_dio_logger
go_router           connectivity_plus           flutter_secure_storage
shared_preferences  flutter_dotenv  flutter_screenutil  google_fonts
cached_network_image  fluttertoast  lottie      shimmer
web_socket_channel  firebase_core  firebase_messaging  firebase_crashlytics
flutter_local_notifications  local_auth  flutter_jailbreak_detection
logger              hive_ce_flutter            path_provider
```
**Dev**
```
build_runner        freezed     json_serializable       injectable_generator
go_router_builder   flutter_lints (or very_good_analysis)
mocktail            bloc_test   flutter_launcher_icons  flutter_native_splash
```

---

## 23. Execution Tracker

Legend: ⬜ Pending · 🔄 In progress · ✅ Done

| Phase | Title | Status | Notes |
|-------|-------|--------|-------|
| 0 | Tooling & prerequisites | ✅ | flutterfire_cli 1.4.1 installed (`~/.pub-cache/bin`); Flutter 3.44.1 stable |
| 1 | Scaffold & folder structure | ✅ | `flutter create` done; core/features tree; deps added |
| 2 | DI (get_it + injectable) | ✅ | `di.config.dart` imported (injectable 3.x); ApiClient @LazySingleton |
| 3 | Env config & flavors | 🔄 | `.env`+AppConfig done; **Android flavors done; iOS schemes pending (needs Xcode)** |
| 4 | Theme & palette (dark, #FF4B00) | ✅ | AppColors extension + BondeTheme.dark |
| 5 | Shared widgets / toasts / dialogs | ✅ | UiFeedbackService + BondeSnackBar/Loading/Empty/Error |
| 6 | Storage layer | ✅ | TokenStorage + PrefsStorage + StorageModule |
| 7 | API / networking (Dio) | ✅ | DioProvider/ApiClient/interceptors; error mapping in ApiClient; **payloads verified against live backend** |
| 8 | Auth + Session Bloc + models | ✅ | SessionCubit + AuthBloc + freezed models; aligned to real DTOs (tokens, registrationToken, resetToken) |
| 9 | Routing (go_router) | ✅ | router + session guard + bottom-nav shell |
| 10 | Network monitoring | ✅ | ConnectivityService + ConnectivityCubit |
| 11 | Socket abstraction (stubbed) | ✅ | WebSocketService stub via web_socket_channel |
| 12 | Notifications (new Firebase) | ⬜ | **needs Firebase account access** |
| 13 | Security & biometrics | ✅ | BiometricService (+ local_auth 3.x API) |
| 14 | Logging & crash reporting | ✅ | LoggingService (logger); Crashlytics when Firebase lands |
| 15 | Utilities | ✅ | MoneyFormatter / DateHelpers / Validators |
| 16 | Testing & quality | ✅ | 29 tests; analyze clean; smoke test via router+DI |
| 17 | CI/CD | ✅ | GitHub Actions: analyze+test+APK artifact |
| 18 | Branding & polish | ✅ | launcher icons + native splash + "Bonde" label |

<details>
<summary><b>Checklist — per-phase granular</b></summary>

**Phase 1 Scaffold**
- [x] `flutter create . --org com --project-name bonde`
- [x] Create folder structure (core/features)
- [x] Add `flutter_lints` + `analysis_options.yaml`
- [x] Add runtime + dev deps to `pubspec.yaml`

**Phase 2 DI**
- [x] Create `core/di/di.dart`
- [x] Annotate services `@lazySingleton` / blocs `@injectable`
- [x] `dart run build_runner build --delete-conflicting-outputs`

**Phase 3 Env**
- [x] Create `.env` + `.gitignore`
- [x] `lib/core/config/app_config.dart`
- [x] Android productFlavors (dev/prod) + proguard-rules.pro
- [ ] iOS schemes (needs macOS/Xcode)

**Phase 4 Theme**
- [x] `app_palette.dart` (tokens above)
- [x] `AppTheme.dark` + `ThemeExtension<AppColors>`
- [x] `TextTheme` + font family
- [ ] `ScreenUtilInit(size: 390×844)`
- [ ] `ThemeCubit` (dark locked)

**Phase 5 UI**
- [x] Global `navigatorKey` + `scaffoldMessengerKey`
- [x] `UiFeedbackService` (toast/snackbar/dialog/loading)
- [ ] Shared widgets: buttons, inputs, appbars, skeletons, empty/error states (skeletons pending)

**Phase 6 Storage**
- [x] `TokenStorage` (secure) + `PrefsStorage` (shared_prefs)
- [ ] `OfflineCache` (hive)
- [x] Register in DI

**Phase 7 API**
- [x] Dio base instance + timeouts
- [x] Auth / Refresh interceptors (+ log via PrettyDioLogger)
- [x] `ApiFailure` + error mapping
- [x] `Endpoints` const map
- [x] `Money` formatter (utils) + `PaginatedResponse<T>`
- [ ] Verify login/refresh payload shapes from backend Swagger

**Phase 8 Bloc**
- [x] Codegen freezed models
- [x] `SessionCubit` + `AuthBloc` (+ register/verify/forgot flows)
- [ ] `BlocObserver`
- [x] Logout + session restore on boot

**Phase 9 Router**
- [x] Route table + shell routes
- [x] Auth redirect guards (refreshListenable)
- [x] Error builder

**Phase 10 Connectivity**
- [x] `ConnectivityCubit` + service
- [ ] offline banner

**Phase 11 Socket**
- [x] `SocketService` interface + websocket stub
- [ ] `SocketCubit` + reconnect/backoff skeleton

**Phase 12 Notifications**
- [ ] Firebase project creation (user)
- [ ] `flutterfire configure` + platform wiring
- [ ] Permission flow (Android 13 / iOS)
- [ ] Foreground/background/terminated handlers + deep links
- [ ] `NotificationCubit` feed + unread badge

**Phase 13 Security**
- [ ] Release obfuscation config
- [ ] Cleartext disabled (release)
- [ ] Cert pinning (confirm backend host)
- [x] `local_auth` unlock + `BiometricService`

**Phase 14 Logging/Errors**
- [x] `logger` setup (`LoggingService`)
- [ ] `BlocObserver` logging + global error handlers → Crashlytics
- [ ] Failure → toast mapping

**Phase 15 Utilities**
- [x] money, validators, date/fmt

**Phase 16 Testing**
- [x] Money + validator + date unit tests
- [x] SessionCubit tests + widget smoke test
- [x] `flutter analyze` + `flutter test` green (29 tests)

**Phase 17 CI/CD**
- [x] GitHub Actions workflow (analyze, test + coverage, dev APK artifact)

**Phase 18 Branding**
- [x] App icon (orange wallet card, generated PNG) — flutter_launcher_icons
- [x] Native splash (dark bg + logo) — flutter_native_splash
- [x] Rename bundle/display name → "Bonde" (+ Android permissions INTERNET/USE_BIOMETRIC)
</details>

---

## 24. Change Log

| Date | Change |
|------|--------|
| 2026-09-15 | Initial plan created. Dark theme + brand `#FF4B00` locked. App identity **Bonde** / `com.bonde`. Decisions: Android+iOS, new Firebase, REST chat w/ socket-ready abstraction, biometrics included. |
| 2026-09-15 | Phases 0–11, 13–16 implemented. `flutter analyze` clean, 29 tests green. Key fixes: ApiClient → `@LazySingleton` (fixed eager DI ordering bug surfaced by smoke test); error mapping moved out of interceptor into `ApiClient._safe`; freezed states kept out of `part` files; injected dependency callbacks cannot pass `ApiFailure` through `handler.next()`. `.env`/config merge (dart-define > env > defaults). |
| 2026-09-15 | Phase 3 (Android): `productFlavors` dev/stage/prod + proguard release minify — `app-dev-debug.apk` builds. Phase 17: GitHub Actions CI. Phase 18: launcher icon + native splash generated; display name "Bonde"; Android INTERNET + USE_BIOMETRIC permissions. iOS schemes deferred (needs Xcode). |
| 2026-09-15 | Backend live — verified payload alignment. Auth flows corrected to real contract: `/refresh` sends JSON body + honours `expiresIn`; `/verify-email` = `{token,code}` using `registrationToken` from `/register`; `/reset-password` is **PATCH** `{token,newPassword}` (resetToken via `/verify-reset-otp` = `{email,code}`); error `message` parsed as array-or-string; `/auth/me` maps AuthPrincipalDto (`userId`, role, userMetadata). Verified live: 401 envelope `{statusCode,error,message[],timestamp,path}`; `/register` → `{status,registrationToken}`. Login success not exercisable locally (Supabase idp → 503). |
| 2026-09-15 | Group A plumbing complete: `AppRoutes` deep-link constants (+ fixed `/verify-email` unreachable-while-logged-out redirect bug); `BondeBlocObserver` (state/transition/error logging via LoggingService, wired in `main`); `ThemeCubit` (dark-locked) + `ScreenUtilInit(390×844)` + `themeMode` wiring in `BondeApp`; shared widgets `BondeButton` (primary/outlined/text + loading), `BondeTextField` (label/password-toggle/error), `BondeAppBar`, `SkeletonBox`/`SkeletonListRow`; `OfflineCache` — Hive-backed (`hive` + `hive_flutter` added, opened in bootstrap). `flutter analyze` clean, 35 tests green (5 new widget smoke tests), `app-debug.apk` builds. |
