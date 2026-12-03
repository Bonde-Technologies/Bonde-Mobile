import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

class MockStorage extends Mock implements FlutterSecureStorage {}

Response<T> response<T>(T data) => Response(
  data: data,
  requestOptions: RequestOptions(path: '/'),
);

class Harness {
  final api = MockApi();
  final storage = MockStorage();
  final calls = <String>[];
  final customer = <String, dynamic>{
    'status': 'PENDING',
    'bankStatus': 'PENDING',
  };
  final profile = <String, dynamic>{
    'phone': '+2348000000000',
    'phoneVerified': false,
  };
  bool rejectFirstOtp = false, rejectCardholder = false, rejectInitiate = false;
  int attempts = 0;
  Harness() {
    when(() => api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
      (_) async => response({
        'userId': 'user',
        'capabilities': {'configured': true},
        'customer': Map<String, dynamic>.from(customer),
      }),
    );
    when(
      () => api.get<Map<String, dynamic>>('/profile'),
    ).thenAnswer((_) async => response(profile));
    when(
      () => api.get<List<dynamic>>('/finance/operations'),
    ).thenAnswer((_) async => response(<dynamic>[]));
    when(
      () => storage.read(key: any(named: 'key')),
    ).thenAnswer((_) async => null);
    when(
      () => api.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
    ).thenAnswer((call) async {
      final path = call.positionalArguments.first as String;
      calls.add(path);
      if (path.endsWith('/reconcile')) {
        customer.addAll({
          'bankAccountId': 'bank-1',
          'bankStatus': 'READY',
          'bankAccountNumber': '0000000000',
          'bankAccountName': 'QA User',
        });
        return response({'reconciled': false});
      }
      if (path.endsWith('/initiate')) {
        if (rejectInitiate) {
          throw const ApiFailure(
            kind: FailureKind.validation,
            statusCode: 400,
            message: 'Safe Haven could not start identity verification.',
          );
        }
        return response({'identityId': 'identity-1'});
      }
      if (path.endsWith('/complete')) {
        if (rejectFirstOtp && attempts++ == 0) {
          throw const ApiFailure(
            kind: FailureKind.business,
            statusCode: 400,
            message: 'Safe Haven could not validate that code.',
          );
        }
        customer.addAll({
          'bankAccountId': 'bank-1',
          'bankStatus': 'READY',
          'bankAccountNumber': '0000000000',
          'bankAccountName': 'QA User',
        });
        return response({'completed': true});
      }
      if (path.endsWith('/cardholder')) {
        expect(customer['bankStatus'], 'READY');
        expect(call.namedArguments[#data], isNot(contains('phone')));
        if (rejectCardholder) {
          throw const ApiFailure(
            kind: FailureKind.server,
            statusCode: 503,
            message: 'Cardholder setup unavailable',
          );
        }
        customer.addAll({
          'sudoId': 'sudo-1',
          'sudoStatus': 'READY',
          'status': 'READY',
        });
        return response({'completed': true});
      }
      throw StateError('Unexpected POST');
    });
  }
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FinanceSetupScreen(
          repository: FinanceRepository(api, storage: storage),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(
        customer['bankStatus'] == 'READY'
            ? 'Complete card setup'
            : 'Complete banking verification',
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester) async {
    const fields = {
      'Legal first name': 'QA',
      'Legal last name': 'User',
      'Date of birth (YYYY-MM-DD)': '1990-01-01',
      'Identity number': '22200000000',
      'Residential address': '1 Test Road',
      'City': 'Lagos',
      'State': 'Lagos',
      'Postal code': '100001',
    };
    for (final field in fields.entries) {
      final target = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == field.key,
      );
      await tester.ensureVisible(target);
      await tester.enterText(target, field.value);
      tester.testTextInput.hide();
      await tester.pump();
    }
    final button = find.text('Continue verification');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> verify(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
  }
}

void main() {
  test('birth dates format digits and reject impossible or future dates', () {
    final formatter = BirthDateInputFormatter();
    final result = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '19900228',
        selection: TextSelection.collapsed(offset: 8),
      ),
    );
    expect(result.text, '1990-02-28');
    expect(result.selection.extentOffset, 10);
    expect(validBirthDate('1990-02-28'), true);
    expect(validBirthDate('2000-02-29'), true);
    expect(validBirthDate('1990-02-30'), false);
    expect(validBirthDate('1990-13-01'), false);
    expect(validBirthDate('2990-01-01'), false);
    expect(validBirthDate('1990-1-1'), false);
  });
  testWidgets('loading failure offers retry and does not keep spinning', (
    tester,
  ) async {
    final h = Harness();
    when(() => h.api.get<Map<String, dynamic>>('/finance/overview')).thenThrow(
      const ApiFailure(
        kind: FailureKind.network,
        message: 'No internet connection. Please try again.',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: FinanceSetupScreen(
          repository: FinanceRepository(h.api, storage: h.storage),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    when(() => h.api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
      (_) async => response({
        'userId': 'user',
        'capabilities': {'configured': true},
        'customer': h.customer,
      }),
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Complete banking verification'), findsOneWidget);
  });
  testWidgets('date field offers calendar and formats typing', (tester) async {
    final h = Harness();
    await h.open(tester);
    final date = find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          w.decoration?.labelText == 'Date of birth (YYYY-MM-DD)',
    );
    await tester.ensureVisible(date);
    await tester.enterText(date, '19900228');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(date).controller!.text, '1990-02-28');
    await tester.tap(find.byTooltip('Choose date of birth'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets(
    'unverified contact uses Safe Haven OTP before creating the Sudo cardholder; failed OTP can be corrected',
    (tester) async {
      final h = Harness()..rejectFirstOtp = true;
      await h.open(tester);
      await h.fill(tester);
      expect(h.calls, ['/finance/identity/bank/initiate']);
      expect(find.text('Verify your bank identity'), findsOneWidget);
      await h.verify(tester);
      expect(
        find.text('Safe Haven could not validate that code.'),
        findsOneWidget,
      );
      expect(h.calls, isNot(contains('/finance/identity/cardholder')));
      await h.verify(tester);
      expect(h.calls, [
        '/finance/identity/bank/initiate',
        '/finance/identity/bank/complete',
        '/finance/identity/bank/complete',
        '/finance/identity/cardholder',
      ]);
      expect(h.profile['phoneVerified'], false);
      expect(
        find.text('Your banking verification is complete.'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'saves a changed contact number before requesting bank identity verification without sending SMS',
    (tester) async {
      final h = Harness();
      when(
        () => h.api.patch<void>('/profile', data: any(named: 'data')),
      ).thenAnswer((call) async {
        h.calls.add('/profile/contact');
        h.profile['phone'] = (call.namedArguments[#data] as Map)['phone'];
        return Response<void>(requestOptions: RequestOptions(path: '/profile'));
      });
      await h.open(tester);
      final phone = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == 'Contact phone (+234...)',
      );
      await tester.ensureVisible(phone);
      await tester.enterText(phone, '+2348000000001');
      tester.testTextInput.hide();
      await h.fill(tester);
      expect(h.calls, ['/profile/contact', '/finance/identity/bank/initiate']);
      expect(h.profile['phoneVerified'], false);
    },
  );
  testWidgets(
    'processing setup is disabled and manual refresh recovers the owned account without another creation',
    (tester) async {
      final h = Harness();
      h.customer['bankStatus'] = 'PROCESSING';
      await tester.pumpWidget(
        MaterialApp(
          home: FinanceSetupScreen(
            repository: FinanceRepository(h.api, storage: h.storage),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Complete banking verification',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.ensureVisible(find.text('Refresh status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refresh status'));
      await tester.pumpAndSettle();
      expect(h.calls, ['/finance/identity/reconcile']);
      expect(find.text('Complete card setup'), findsOneWidget);
    },
  );
  testWidgets(
    'initiation rejection shows recovery without creating account or cardholder',
    (tester) async {
      final h = Harness()..rejectInitiate = true;
      await h.open(tester);
      await h.fill(tester);
      expect(
        find.text('Safe Haven could not start identity verification.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(h.calls, ['/finance/identity/bank/initiate']);
      expect(find.text('Verify your bank identity'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Complete banking verification',
              ),
            )
            .onPressed,
        isNotNull,
      );
    },
  );
  testWidgets('cancelling the provider OTP never creates a cardholder', (
    tester,
  ) async {
    final h = Harness();
    await h.open(tester);
    await h.fill(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(h.calls, ['/finance/identity/bank/initiate']);
  });
  testWidgets(
    'an existing bank account skips another identity OTP and resumes card setup',
    (tester) async {
      final h = Harness();
      h.customer.addAll({'bankStatus': 'READY', 'bankAccountId': 'bank-1'});
      await h.open(tester);
      await h.fill(tester);
      expect(h.calls, ['/finance/identity/cardholder']);
    },
  );
  testWidgets(
    'cardholder failure retains and shows the successfully created subaccount',
    (tester) async {
      final h = Harness()..rejectCardholder = true;
      await h.open(tester);
      await h.fill(tester);
      await h.verify(tester);
      expect(find.text('Cardholder setup unavailable'), findsOneWidget);
      expect(find.textContaining('0000000000'), findsOneWidget);
      expect(find.text('Complete card setup'), findsOneWidget);
    },
  );
}
