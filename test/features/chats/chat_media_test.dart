import 'dart:typed_data';

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/voice_recording_dialog.dart';
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:record/record.dart';

import '../../helpers/passcode_entry_fakes.dart';

class _Api extends Mock implements ApiClient {}

class _Upload extends Mock implements Dio {}

class _Recorder extends Mock implements AudioRecorder {}

Response<Map<String, dynamic>> _response(Map<String, dynamic> data) => Response(
  requestOptions: RequestOptions(path: '/test'),
  data: data,
);
void main() {
  late EntrySession aiSession;
  setUp(() {
    aiSession = EntrySession(unlocked: true);
  });
  tearDown(() async {
    await aiSession.close();
  });
  setUpAll(() => registerFallbackValue(Options()));
  test(
    'attachments are uploaded separately and bound using server-issued IDs',
    () async {
      final api = _Api(), upload = _Upload();
      final repo = ChatsRepository(api, uploadClient: upload);
      when(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat/files/upload-url',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).thenAnswer(
        (_) async => _response({
          'id': 'file',
          'uploadUrl': 'https://storage.example/signed',
        }),
      );
      when(
        () => upload.put<dynamic>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(path: '/signed')),
      );
      when(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat/files/file/complete',
          showProcessing: false,
        ),
      ).thenAnswer(
        (_) async => _response({
          'id': 'file',
          'name': 'receipt.pdf',
          'size': 9,
          'contentType': 'application/pdf',
        }),
      );
      final file = await repo.uploadFile(
        'chat',
        'receipt.pdf',
        'application/pdf',
        Uint8List.fromList('%PDF-test'.codeUnits),
      );
      expect(file.name, 'receipt.pdf');
      final options =
          verify(
                () => upload.put<dynamic>(
                  'https://storage.example/signed',
                  data: any(named: 'data'),
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.headers, {
        'Content-Type': 'application/pdf',
        'Content-Length': 9,
      });
      when(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat/turns',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).thenAnswer(
        (_) async => _response({
          'id': 'turn',
          'message': {
            'id': 'message',
            'role': 'USER',
            'content': 'Review receipt',
            'createdAt': '2026-12-02T00:00:00Z',
            'files': [
              {
                'id': 'file',
                'name': 'receipt.pdf',
                'size': 9,
                'contentType': 'application/pdf',
              },
            ],
          },
        }),
      );
      final sent = await repo.sendFiles('chat', 'Review receipt', [file]);
      expect(sent.files.single.name, 'receipt.pdf');
      final payload =
          verify(
                () => api.post<Map<String, dynamic>>(
                  '/chats/chat/turns',
                  data: captureAny(named: 'data'),
                  showProcessing: false,
                ),
              ).captured.single
              as Map;
      expect(payload['fileIds'], ['file']);
      expect(payload.containsKey('uploadUrl'), isFalse);
    },
  );
  test(
    'retired upload cannot start storage or finalize with another account',
    () async {
      final api = _Api(), upload = _Upload();
      var current = true;
      when(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat/files/upload-url',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).thenAnswer((_) async {
        current = false;
        return _response({
          'id': 'file',
          'uploadUrl': 'https://storage.example/signed',
        });
      });
      await expectLater(
        ChatsRepository(api, uploadClient: upload).uploadFile(
          'chat',
          'receipt.pdf',
          'application/pdf',
          Uint8List.fromList([1]),
          mayContinue: () => current,
        ),
        throwsStateError,
      );
      verifyZeroInteractions(upload);
      verifyNever(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat/files/file/complete',
          showProcessing: false,
        ),
      );
      verifyNever(() => api.delete<dynamic>(any()));
    },
  );
  test('oversized uploads fail before any API or storage call', () async {
    final api = _Api();
    await expectLater(
      ChatsRepository(api).uploadFile(
        'chat',
        'large.pdf',
        'application/pdf',
        Uint8List(5 * 1024 * 1024 + 1),
      ),
      throwsFormatException,
    );
    verifyZeroInteractions(api);
  });
  test(
    'cloud file streams are bounded without requiring a local path',
    () async {
      final bytes = await readChatFileBytes(
        Stream.fromIterable([
          Uint8List.fromList([1, 2]),
          Uint8List.fromList([3]),
        ]),
        maxBytes: 3,
      );
      expect(bytes, [1, 2, 3]);
      await expectLater(
        readChatFileBytes(
          Stream.fromIterable([Uint8List(2), Uint8List(2)]),
          maxBytes: 3,
        ),
        throwsFormatException,
      );
    },
  );
  testWidgets(
    'voice recording waits for an explicit tap and explains denied permission',
    (tester) async {
      final recorder = _Recorder();
      when(recorder.hasPermission).thenAnswer((_) async => false);
      when(recorder.dispose).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
          home: Scaffold(body: VoiceRecordingDialog(recorder: recorder)),
        ),
      );
      verifyNever(recorder.hasPermission);
      await tester.tap(find.text('Start recording'));
      await tester.pumpAndSettle();
      expect(
        find.text('Microphone permission is required to record.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'unsupported checkout configuration never initializes a webview',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
          home: const HostedCheckoutScreen(
            checkout: {'redirectUrl': 'https://attacker.example/checkout'},
            returnHost: 'api.example.test',
          ),
        ),
      );
      expect(find.text('Unsupported payment provider.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
