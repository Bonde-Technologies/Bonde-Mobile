import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/presentation/service_purchase_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as c;
import '33-service-orders-subscription-assistance-capture_current_test_test.dart' as data;

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/33-service-orders-subscription-assistance/after').createSync(recursive:true);
  WidgetController.hitTestWarningShouldBeFatal = true;
  setUpAll(() => registerFallbackValue(DateTime(2027)));
  for (final cfg in c.configs) {
    testWidgets('${cfg.name} payment reminder dialogs', (t) async {
      final session = EntrySession(unlocked: true);
      addTearDown(session.close);
      final repo = data.Repo();
      when(() => repo.remindService('order-1', any())).thenAnswer((_) async {});
      await c.setupCapture(t, cfg);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: BondeTheme.dark(),
            builder: (_, child) => BlocProvider<SessionCubit>.value(
              value: session.cubit,
              child: child!,
            ),
            home: ServicePurchaseScreen(
              quote: data.sampleQuote(),
              repository: repo,
              existingOrder: data.sampleOrder('SUCCEEDED'),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Set payment reminder'));
      await t.pumpAndSettle();
      await t.tap(find.text('Set payment reminder'));
      await t.pumpAndSettle();
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      await t.tap(find.text('${tomorrow.day}').last);
      await t.pumpAndSettle();
      await data.snap(t, key, '${cfg.name}-bill-reminder-date');
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      await data.snap(t, key, '${cfg.name}-bill-reminder-after-date');
      if (true) {
        expect(find.byType(TimePickerDialog), findsOneWidget);
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        verifyNever(() => repo.remindService(any(), any()));
        await data.snap(t, key, '${cfg.name}-bill-reminder-confirmation');
        await t.tap(find.text('Cancel'));
        await t.pumpAndSettle();
        verifyNever(() => repo.remindService(any(), any()));
        await data.snap(t, key, '${cfg.name}-bill-reminder-cancelled');
      } else {
        expect(find.text('Reminder scheduled'), findsOneWidget);
        verify(() => repo.remindService('order-1', any())).called(1);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
}
