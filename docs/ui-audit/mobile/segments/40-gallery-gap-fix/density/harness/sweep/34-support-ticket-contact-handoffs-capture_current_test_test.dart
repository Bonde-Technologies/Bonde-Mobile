import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/features/profile/presentation/profile_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/support_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as c;

class Api extends Mock implements ApiClient {}

const id = '11111111-1111-4111-8111-111111111111';
const createdId = '22222222-2222-4222-8222-222222222222';
const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
const out =
    'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/34-support-ticket-contact-handoffs/$phase';
Map<String, dynamic> ticket({
  String status = 'OPEN',
  bool empty = false,
  String ticketId = id,
}) => {
  'id': ticketId,
  'subject': 'Checking a pending purchase',
  'status': status,
  'createdAt': '2026-12-27T09:00:00Z',
  'updatedAt': '2026-12-27T10:00:00Z',
  'messages': empty
      ? <dynamic>[]
      : [
          {
            'id': 'message-1',
            'role': 'USER',
            'body':
                'Please help me check a pending purchase. This is a synthetic audit example.',
            'createdAt': '2026-12-27T09:00:00Z',
          },
          {
            'id': 'message-2',
            'role': 'SUPPORT',
            'body':
                'Please keep the purchase pending while its status is checked.',
            'createdAt': '2026-12-27T10:00:00Z',
          },
        ],
};
Response<dynamic> response(Object? data) => Response<dynamic>(
  requestOptions: RequestOptions(path: 'synthetic'),
  data: data,
);
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 35));
  });
  await t.pump();
  await t.runAsync(() async {
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

Future<void> lower(WidgetTester t) async {
  final f = find.byType(SingleChildScrollView).last;
  for (var pass = 0; pass < 3; pass++) {
    await t.drag(f, const Offset(0, -2000));
    await t.pumpAndSettle();
  }
}

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/34-support-ticket-contact-handoffs/after').createSync(recursive:true);
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in c.configs) {
    group(cfg.name, () {
      late Api api;
      late EntrySession session;
      late bool sent;
      late Map<String, dynamic> record;
      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        await ProfilePreferences.instance.bind(null);
        await ProfilePreferences.instance.bind('owner');
        session = EntrySession(unlocked: true, id: 'owner');
        api = Api();
        getIt.registerSingleton<ApiClient>(api);
        sent = false;
        record = ticket();
        when(() => api.get<dynamic>(any())).thenAnswer((i) async {
          final path = i.positionalArguments.first;
          return response(
            path == '/profile/support'
                ? [
                    {
                      'id': record['id'],
                      'subject': record['subject'],
                      'status': record['status'],
                      'updatedAt': record['updatedAt'],
                    },
                  ]
                : record,
          );
        });
        when(
          () => api.post<dynamic>(any(), data: any(named: 'data')),
        ).thenAnswer((i) async {
          sent = true;
          final body = i.namedArguments[#data] as Map<String, dynamic>;
          if (i.positionalArguments.first == '/profile/support') {
            record = {
              ...ticket(ticketId: createdId),
              'subject': body['subject'],
              'messages': [
                {
                  'id': 'created-message',
                  'role': 'USER',
                  'body': body['message'],
                  'createdAt': '2026-12-27T09:00:00Z',
                },
              ],
            };
          }
          return response(record);
        });
      });
      tearDown(() async {
        await session.close();
        await getIt.reset();
        await ProfilePreferences.instance.bind(null);
      });
      Future<GlobalKey> mount(
        WidgetTester t,
        Widget child, {
        bool loading = false,
      }) async {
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
              home: child,
            ),
          ),
        );
        if (loading) {
          await t.pump(const Duration(milliseconds: 200));
        } else {
          await t.pumpAndSettle();
        }
        return key;
      }

      Future<void> shots(
        WidgetTester t,
        GlobalKey key,
        String scene, {
        String? action,
      }) async {
        await snap(t, key, '${cfg.name}-$scene-top');
        await lower(t);
        if (phase == 'after' && action != null) {
          await t.ensureVisible(find.text(action));
          await t.pumpAndSettle();
          expect(find.text(action).hitTestable(), findsOneWidget);
        }
        await snap(t, key, '${cfg.name}-$scene-lower');
      }

      for (final status in ['OPEN', 'PENDING', 'RESOLVED']) {
        testWidgets('ticket $status', (t) async {
          record = ticket(status: status);
          final key = await mount(t, const SupportTicketScreen(id: id));
          await shots(
            t,
            key,
            'ticket-${status.toLowerCase()}',
            action: status == 'RESOLVED' ? null : 'Send reply',
          );
        });
      }
      testWidgets('empty conversation', (t) async {
        record = ticket(empty: true);
        final key = await mount(t, const SupportTicketScreen(id: id));
        await shots(t, key, 'ticket-empty', action: 'Send reply');
      });
      testWidgets('Help and requests', (t) async {
        final key = await mount(t, const SupportScreen());
        await shots(t, key, 'help');
      });
      testWidgets('contact form', (t) async {
        final key = await mount(t, const SupportScreen());
        await t.ensureVisible(find.text('Contact support'));
        await t.pumpAndSettle();
        await t.tap(find.text('Contact support'));
        await t.pumpAndSettle();
        await shots(t, key, 'contact-form', action: 'Send request');
      });
      for (final failure in ['reply-error', 'refresh-error']) {
        testWidgets(failure, (t) async {
          when(() => api.get<dynamic>('/profile/support/$id')).thenAnswer((
            _,
          ) async {
            if (sent && failure == 'refresh-error')
              throw StateError('Controlled read outage');
            return response(record);
          });
          if (failure == 'reply-error')
            when(
              () => api.post<dynamic>(any(), data: any(named: 'data')),
            ).thenThrow(StateError('Controlled send failure'));
          final key = await mount(t, const SupportTicketScreen(id: id));
          final field = find.byType(TextField).last;
          await t.ensureVisible(field);
          await t.enterText(field, 'Synthetic follow-up for this request.');
          FocusManager.instance.primaryFocus?.unfocus();
          await t.pumpAndSettle();
          await t.ensureVisible(
            find.byWidgetPredicate(
              (w) => w is ProfileButton && w.label == 'Send reply',
            ),
          );
          await t.pumpAndSettle();
          await t.tap(
            find.byWidgetPredicate(
              (w) => w is ProfileButton && w.label == 'Send reply',
            ),
          );
          await t.pumpAndSettle();
          await t.pump(const Duration(seconds: 5));
          await t.pumpAndSettle();
          await shots(t, key, failure, action: 'Send reply');
        });
      }
      testWidgets('created request handoff', (t) async {
        await c.setupCapture(t, cfg);
        final key = GlobalKey();
        final router = GoRouter(
          initialLocation: '/app/profile/support',
          routes: [
            GoRoute(
              path: '/app/profile/support',
              builder: (_, _) => const SupportScreen(),
            ),
            GoRoute(
              path: '/app/profile/support/:ticketId',
              builder: (_, state) =>
                  SupportTicketScreen(id: state.pathParameters['ticketId']!),
            ),
          ],
        );
        addTearDown(router.dispose);
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: BondeTheme.dark(),
              routerConfig: router,
              builder: (_, child) => BlocProvider<SessionCubit>.value(
                value: session.cubit,
                child: child!,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Contact support'));
        await t.pumpAndSettle();
        await t.tap(find.text('Contact support'));
        await t.pumpAndSettle();
        for (final item in [
          ('Subject', 'Synthetic support request'),
          ('How can we help?', 'This is a synthetic contact flow audit.'),
        ]) {
          final f = find.descendant(
            of: find.byWidgetPredicate(
              (w) => w is BondeTextField && w.label == item.$1,
            ),
            matching: find.byType(TextField),
          );
          await t.ensureVisible(f);
          await t.enterText(f, item.$2);
          await t.pumpAndSettle();
        }
        await t.ensureVisible(
          find.byWidgetPredicate(
            (w) => w is ProfileButton && w.label == 'Send request',
          ),
        );
        await t.pumpAndSettle();
        await t.tap(
          find.byWidgetPredicate(
            (w) => w is ProfileButton && w.label == 'Send request',
          ),
        );
        await t.pumpAndSettle();
        await shots(t, key, 'contact-sent');
        await t.pumpWidget(const SizedBox());
      });
      if (cfg.name == '390' || cfg.name == '320200') {
        for (final mode in ['loading', 'error', 'missing']) {
          testWidgets('ticket $mode', (t) async {
            when(() => api.get<dynamic>('/profile/support/$id')).thenAnswer(
              (_) => mode == 'loading'
                  ? Completer<Response<dynamic>>().future
                  : Future.error(
                      mode == 'missing'
                          ? const ApiFailure(
                              kind: FailureKind.server,
                              statusCode: 404,
                              message:
                                  'This support request could not be found. Reopen Help & support.',
                            )
                          : StateError('Controlled outage'),
                    ),
            );
            final key = await mount(
              t,
              const SupportTicketScreen(id: id),
              loading: mode == 'loading',
            );
            await snap(t, key, '${cfg.name}-ticket-$mode');
          });
        }
        testWidgets('history unavailable', (t) async {
          when(
            () => api.get<dynamic>('/profile/support'),
          ).thenThrow(StateError('Controlled history failure'));
          final key = await mount(t, const SupportScreen());
          await shots(t, key, 'history-error');
        });
      }
    });
  }
}
