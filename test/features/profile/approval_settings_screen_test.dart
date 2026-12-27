import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:bonde/features/profile/presentation/approval_settings_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/finance_confirmation.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/set_design_size.dart';

class _Api extends Mock implements ApiClient {}

class _Finance extends Mock implements FinanceRepository {}

void main() {
  late _Api api;
  late _Finance finance;
  setUp(() {
    api = _Api();
    finance = _Finance();
    getIt.registerSingleton<ApiClient>(api);

    registerFinanceConfirmation();
    when(() => api.get<dynamic>('/thresholds?pageSize=100')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: {'items': <Map<String, dynamic>>[]},
      ),
    );
    when(
      () => finance.execute(any(), any()),
    ).thenAnswer((_) async => {'status': 'SUCCEEDED'});
  });
  tearDown(() => getIt.reset());

  Future<void> pump(
    WidgetTester tester, {
    bool useDefaultFinance = false,
  }) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: ApprovalSettingsScreen(
            finance: useDefaultFinance ? null : finance,
          ),
        ),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Approval amount'));
    await tester.tap(find.text('Approval amount'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'default screen creates its finance repository without a DI registration',
    (tester) async {
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        const ApiFailure(
          kind: FailureKind.network,
          message: 'Overview unavailable',
        ),
      );
      await pump(tester, useDefaultFinance: true);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      verify(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
      expect(find.text('Overview unavailable'), findsOneWidget);
    },
  );

  testWidgets('invalid amount cannot reach passcode or save', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '-1');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a positive amount with up to two decimal places.'),
      findsOneWidget,
    );
    expect(find.byType(EnterPasscodeScreen), findsNothing);
    verifyNever(() => finance.execute(any(), any()));
  });

  testWidgets('cancelling passcode leaves the setting unchanged', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(EnterPasscodeScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(EnterPasscodeScreen))).pop();
    await tester.pumpAndSettle();
    verifyNever(() => finance.execute(any(), any()));
    expect(find.text('5000.00'), findsOneWidget);
  });

  testWidgets('confirmed setting uses the finance command and zero debit', (
    tester,
  ) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '10.5');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    final command =
        verify(() => finance.execute(captureAny(), '1234')).captured.single
            as Map;
    expect(command, {
      'kind': 'THRESHOLDS',
      'currency': 'NGN',
      'amount': '0.00',
      'fee': '0.00',
      'thresholdType': 'LARGE_AMOUNT',
      'thresholdActive': true,
      'thresholdValue': '10.50',
    });
    verify(() => api.get<dynamic>('/thresholds?pageSize=100')).called(2);
  });

  testWidgets('failed save reports failure and allows retry', (tester) async {
    when(() => finance.execute(any(), any())).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Connection lost'),
    );
    await pump(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Connection lost'), findsOneWidget);
    await tester.tap(find.text('Approval amount'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
