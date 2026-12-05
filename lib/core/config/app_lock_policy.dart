import 'package:flutter/foundation.dart';

import '../di/di.dart';
import 'app_config.dart';

/// Opt-in local session-lock override for emulator QA builds only.
/// Authentication and server-verified financial passcodes are independent.
bool appLockTestingOverrideAllowed({
  required AppFlavor flavor,
  bool debugBuild = kDebugMode,
  bool requested = const bool.fromEnvironment('BONDE_TEST_DISABLE_APP_LOCK'),
}) => debugBuild && flavor == AppFlavor.dev && requested;

bool get sessionLockDisabledForTesting =>
    getIt.isRegistered<AppConfig>() &&
    appLockTestingOverrideAllowed(flavor: getIt<AppConfig>().flavor);
