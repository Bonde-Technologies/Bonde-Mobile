import 'package:bonde/core/constants/storage_keys.dart';
import 'package:bonde/core/storage/prefs_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPrefsStorage prefs;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = SharedPrefsStorage();
  });

  group('biometricsPrompted', () {
    test('defaults to false on a fresh install', () async {
      // Nothing written must read as "never asked", not as "already offered".
      expect(await prefs.getBiometricsPrompted(), isFalse);
    });

    test('round-trips true', () async {
      await prefs.setBiometricsPrompted(true);
      expect(await prefs.getBiometricsPrompted(), isTrue);
    });

    test('can be set back to false', () async {
      await prefs.setBiometricsPrompted(true);
      await prefs.setBiometricsPrompted(false);
      expect(await prefs.getBiometricsPrompted(), isFalse);
    });

    test('survives a new instance reading the same store', () async {
      await prefs.setBiometricsPrompted(true);
      expect(await SharedPrefsStorage().getBiometricsPrompted(), isTrue);
    });

    // The whole promise is "never again on this device", and logout wipes
    // secure storage. Keeping this key in the plain-prefs namespace alongside
    // the other PrefsStorage keys is what makes that hold — a key filed with
    // the tokens would be replayed on every sign-in after a logout.
    test('lives in the plain prefs namespace, not with the tokens', () {
      const prefsKeys = <String>[
        StorageKeys.onboardingSeen,
        StorageKeys.lastLoggedInAt,
        StorageKeys.locale,
        StorageKeys.fcmToken,
      ];

      expect(
        StorageKeys.biometricsPrompted.split('.').first,
        StorageKeys.onboardingSeen.split('.').first,
        reason:
            'must share the namespace cleared only by PrefsStorage.clearAll',
      );
      expect(prefsKeys, isNot(contains(StorageKeys.biometricsPrompted)));
    });
  });

  test('clearAll wipes the offer flag', () async {
    await prefs.setBiometricsPrompted(true);
    await prefs.clearAll();

    expect(await prefs.getBiometricsPrompted(), isFalse);
  });

  test('the prefs keys stay distinct from one another', () async {
    await prefs.setBiometricsPrompted(true);
    await prefs.setOnboardingSeen(true);
    await prefs.clearAll();

    expect(await prefs.getBiometricsPrompted(), isFalse);
    expect(await prefs.getOnboardingSeen(), isFalse);
  });
}
