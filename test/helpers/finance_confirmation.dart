import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

class _Passcodes extends Mock implements PasscodeRepository {}

class _Biometrics extends Mock implements BiometricService {}

void registerFinanceConfirmation() {
  final services = GetIt.instance;
  if (!services.isRegistered<PasscodeRepository>()) {
    final passcodes = _Passcodes();
    registerFallbackValue(CancelToken());
    when(
      () => passcodes.validate('1234', cancelToken: any(named: 'cancelToken')),
    ).thenAnswer((_) async {});
    services.registerSingleton<PasscodeRepository>(passcodes);
  }
  if (!services.isRegistered<BiometricService>()) {
    services.registerSingleton<BiometricService>(_Biometrics());
  }
}

Future<void> completeFinanceConfirmation(WidgetTester tester) async {
  final reason = find.text('Card details are lost');
  if (reason.evaluate().isNotEmpty) {
    await tester.tap(reason);
    await tester.pumpAndSettle();
  }
  if (find.byType(EnterPasscodeScreen).evaluate().isEmpty) return;
  for (final digit in ['1', '2', '3', '4']) {
    await tester.tap(find.text(digit).last);
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pumpAndSettle();
}
