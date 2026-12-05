import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_lock_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'session lock override requires explicit opt-in on a dev debug build',
    () {
      for (final flavor in AppFlavor.values) {
        for (final debug in [false, true]) {
          for (final requested in [false, true]) {
            final allowed = appLockTestingOverrideAllowed(
              flavor: flavor,
              debugBuild: debug,
              requested: requested,
            );
            if (flavor == AppFlavor.dev && debug && requested) {
              expect(allowed, isTrue);
            } else {
              expect(allowed, isFalse);
            }
          }
        }
      }
    },
  );
}
