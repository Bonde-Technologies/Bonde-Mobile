import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/profile/presentation/card_funding_limit_screen.dart';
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
    when(() => api.get<dynamic>('/finance/card-funding-limit')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: {'limit': '50000.00', 'currency': 'NGN'},
      ),
    );
    when(
      () => finance.execute(any(), any()),
    ).thenAnswer((_) async => {'status': 'SUCCEEDED'});
  });
  tearDown(() => getIt.reset());
  Future<void> pump(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: CardFundingLimitScreen(finance: finance),
        ),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('NGN 50000.00'), findsOneWidget);
    await tester.tap(find.text('Maximum balance per card'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'valid limit uses passcode-bound command and does not debit money',
    (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField), '10.5');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      final command =
          verify(() => finance.execute(captureAny(), '1234')).captured.single
              as Map;
      expect(command, {
        'kind': 'FUNDING_LIMIT',
        'currency': 'NGN',
        'amount': '0.00',
        'fee': '0.00',
        'fundingLimit': '10.50',
      });
      verify(() => api.get<dynamic>('/finance/card-funding-limit')).called(2);
    },
  );
  testWidgets('invalid amount is rejected before saving', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '-1');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Enter zero or a positive amount with up to two decimal places.',
      ),
      findsOneWidget,
    );
    verifyNever(() => finance.execute(any(), any()));
  });
  testWidgets('cancel leaves the current limit unchanged', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('NGN 50000.00'), findsOneWidget);
    verifyNever(() => finance.execute(any(), any()));
  });
  testWidgets('zero limit is allowed to block funding', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    final command =
        verify(() => finance.execute(captureAny(), '1234')).captured.single
            as Map;
    expect(command['fundingLimit'], '0.00');
  });
}
