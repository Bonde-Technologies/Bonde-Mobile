import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_transaction_card.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'bottom_nav_before.dart' as nav;
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../test/helpers/home_header_fakes.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'home_screen_before.dart' as before;
import 'section_header_before.dart' as header;
import 'chat_screen_before.dart' as chat;

class _Repo extends Mock implements ChatsRepository {}

class _Picker extends FilePickerPlatform {
  int calls = 0;
  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    calls++;
    return [];
  }
}

void main() {
  for (final action in ['view-all', 'detail']) {
    testWidgets('archived Home $action callback navigates from under a cover', (
      t,
    ) async {
      final f = HomeHeaderFixture();
      final session = EntrySession(unlocked: true);
      addTearDown(session.close);
      addTearDown(f.cubit.close);
      getIt.registerSingleton<PushService>(f.push);
      addTearDown(() => getIt.reset());
      mockImageAssets(t);
      when(f.repository.recentTransactions).thenAnswer(
        (_) async => [
          HomeTransaction(
            id: 'fixture',
            type: HomeTransactionType.deposit,
            status: HomeTransactionStatus.success,
            approvalStatus: HomeApprovalStatus.approved,
            amount: '10.00',
            currency: 'NGN',
            createdAt: DateTime.utc(2026),
          ),
        ],
      );
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => before.HomeScreen(cubit: f.cubit),
          ),
          GoRoute(
            path: '/cover',
            builder: (_, _) => const Scaffold(body: Text('COVER')),
          ),
          GoRoute(
            path: AppRoutes.transactions,
            builder: (_, _) => const Scaffold(body: Text('ACTIVITY')),
          ),
          GoRoute(
            path: AppRoutes.transactionDetail,
            builder: (_, _) => const Scaffold(body: Text('DETAIL')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      final callback = action == 'view-all'
          ? t
                .widget<header.HomeSectionHeader>(
                  find.byType(header.HomeSectionHeader),
                )
                .onAction!
          : t
                .widget<BondeTransactionCard>(find.byType(BondeTransactionCard))
                .onTap!;
      unawaited(router.push<void>('/cover'));
      await t.pumpAndSettle();
      callback();
      await t.pumpAndSettle();
      expect(
        router.state.uri.path,
        action == 'view-all'
            ? AppRoutes.transactions
            : AppRoutes.transactionDetail.withArg('fixture'),
      );
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
  testWidgets(
    'archived deferred media entry opens picker behind a covering page',
    (t) async {
      mockImageAssets(t);
      final repo = _Repo();
      final credits = Completer<Map<String, dynamic>>();
      when(repo.credits).thenAnswer((_) => credits.future);
      final picker = _Picker();
      final prior = FilePickerPlatform.instance;
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = prior);
      getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
      addTearDown(() => getIt.reset());
      final navigation = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        MaterialApp(
          navigatorKey: navigation,
          theme: BondeTheme.dark(),
          home: chat.ChatScreen(
            repository: repo,
            initialAction: ChatEntryAction.attachment,
          ),
        ),
      );
      await t.pump();
      unawaited(
        navigation.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('COVER')),
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      credits.complete({'total': 100, 'spendable': 100});
      await t.pumpAndSettle();
      expect(find.text('COVER'), findsOneWidget);
      expect(picker.calls, 1);
      await t.pumpWidget(const SizedBox());
      await t.pump();
    },
  );
  testWidgets(
    'archived shell already removes the Home bottom inset: duplicate-inset diagnosis disproved',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(t.view.reset);
      mockImageAssets(t);
      final f = HomeHeaderFixture();
      addTearDown(f.cubit.close);
      getIt.registerSingleton<PushService>(f.push);
      addTearDown(() => getIt.reset());
      await t.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: before.HomeScreen(cubit: f.cubit),
            bottomNavigationBar: nav.BondeBottomNavBar(
              currentIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        MediaQuery.paddingOf(t.element(find.byType(BondeScaffold))).bottom,
        0,
      );
      expect(
        MediaQuery.paddingOf(
          t.element(find.byType(nav.BondeBottomNavBar)),
        ).bottom,
        34,
      );
      await t.pumpWidget(const SizedBox());
      await t.pump();
    },
  );
}
