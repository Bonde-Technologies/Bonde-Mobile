import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';
import '../approvals/approval_samples.dart';

class Repo extends Mock implements ApprovalsRepository {}

class Log extends Mock implements LoggingService {}

void main() {
  testWidgets(
    'actual router replaces approval details when a push changes entity ID',
    (t) async {
      final entry = EntrySession(unlocked: true);
      addTearDown(entry.close);
      final repo = Repo();
      GetIt.I.registerSingleton<ApprovalsRepository>(repo);
      GetIt.I.registerSingleton<LoggingService>(Log());
      GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());
      addTearDown(GetIt.I.reset);
      when(() => repo.get(any())).thenAnswer(
        (i) async => sampleApproval(
          id: i.positionalArguments.first as String,
          description: i.positionalArguments.first == 'first'
              ? 'First merchant'
              : 'Second merchant',
        ),
      );
      final router = createRouter(entry.cubit);
      addTearDown(router.dispose);
      router.go(AppRoutes.approvalDetail.withArg('first'));
      setDesignSize(t);
      await t.pumpWidget(
        MaterialApp.router(
          theme: BondeTheme.dark(),
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: entry.cubit,
            child: child!,
          ),
          routerConfig: router,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('First merchant'), findsWidgets);
      router.go(AppRoutes.approvalDetail.withArg('second'));
      await t.pumpAndSettle();
      expect(find.text('Second merchant'), findsWidgets);
      expect(find.text('First merchant'), findsNothing);
      verify(() => repo.get('second')).called(1);
    },
  );
}
