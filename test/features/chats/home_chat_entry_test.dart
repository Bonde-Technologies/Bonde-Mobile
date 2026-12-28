import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_chat_input_box.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/viewport.dart';

class _Repository extends Mock implements ChatsRepository {}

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
  const draft = TextEditingValue(
    text: 'A saved Home draft',
    selection: TextSelection(baseOffset: 2, extentOffset: 8),
  );
  late _Repository repo;
  late _Picker picker;
  late EntrySession session;
  late Completer<Map<String, dynamic>> credits;
  late GlobalKey<NavigatorState> navigation;
  late List<String> nativeCalls;
  setUp(() {
    repo = _Repository();
    picker = _Picker();
    session = EntrySession(unlocked: true);
    credits = Completer<Map<String, dynamic>>();
    navigation = GlobalKey<NavigatorState>();
    nativeCalls = [];
    when(repo.credits).thenAnswer((_) => credits.future);
    final original = FilePickerPlatform.instance;
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = original);
    getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (call) async {
            nativeCalls.add(call.method);
            return null;
          },
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            null,
          ),
    );
  });
  tearDown(() async {
    await session.close();
    await getIt.reset();
  });
  Future<void> pump(WidgetTester t, ChatEntryAction? action) async {
    credits = Completer<Map<String, dynamic>>();
    when(repo.credits).thenAnswer((_) => credits.future);
    setDesignViewport(t);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp(
          theme: BondeTheme.dark(),
          navigatorKey: navigation,
          home: ChatScreen(
            repository: repo,
            initialDraft: draft,
            initialAction: action,
          ),
        ),
      ),
    );
    await t.pump();
  }

  for (final action in [
    null,
    ChatEntryAction.attachment,
    ChatEntryAction.voice,
  ]) {
    testWidgets(
      'Home draft ${action?.name ?? 'open'} stays unsent through media cancellation',
      (t) async {
        await pump(t, action);
        expect(picker.calls, 0);
        expect(find.text('Voice request'), findsNothing);
        credits.complete({'total': 100, 'spendable': 100});
        await t.pumpAndSettle();
        if (action == ChatEntryAction.voice) {
          expect(find.text('Voice request'), findsOneWidget);
          expect(nativeCalls, isEmpty);
          await t.tap(find.text('Cancel'));
          await t.pumpAndSettle();
          expect(nativeCalls, isNot(contains('hasPermission')));
          expect(nativeCalls, isNot(contains('start')));
        }
        expect(picker.calls, action == ChatEntryAction.attachment ? 1 : 0);
        final input = t.widget<BondeChatInputBox>(
          find.byType(BondeChatInputBox),
        );
        expect(input.controller!.value, draft);
        verifyNever(() => repo.create(any()));
        verifyNever(() => repo.send(any(), any()));
        await t.pumpWidget(const SizedBox());
        await t.pump();
      },
    );
  }
  for (final action in ChatEntryAction.values) {
    for (final interruption in [
      'cover-return',
      'background-return',
      'dispose',
      'account',
      'same-account',
    ]) {
      testWidgets(
        'deferred ${action.name} does not launch after $interruption',
        (t) async {
          await pump(t, action);
          switch (interruption) {
            case 'cover-return':
              unawaited(
                navigation.currentState!.push<void>(
                  MaterialPageRoute(
                    builder: (_) => const Scaffold(body: Text('COVER')),
                  ),
                ),
              );
              await t.pump();
              await t.pump(const Duration(milliseconds: 400));
              navigation.currentState!.pop();
              await t.pump(const Duration(milliseconds: 400));
            case 'background-return':
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.inactive,
              );
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.hidden,
              );
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.paused,
              );
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.hidden,
              );
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.inactive,
              );
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.resumed,
              );
            case 'dispose':
              await t.pumpWidget(const SizedBox());
            case 'account':
              session.replace(id: 'other');
            case 'same-account':
              session.replace();
          }
          credits.complete({'total': 100, 'spendable': 100});
          await t.pumpAndSettle();
          expect(picker.calls, 0);
          expect(find.text('Voice request'), findsNothing);
          expect(nativeCalls, isEmpty);
          verifyNever(() => repo.create(any()));
          await t.pumpWidget(const SizedBox());
          await t.pump();
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
