import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'before/lib/features/profile/presentation/support_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';

class Api extends Mock implements ApiClient {}

const id = '11111111-1111-4111-8111-111111111111',
    createdId = '22222222-2222-4222-8222-222222222222';
Map<String, dynamic> ticket({
  String ticketId = id,
  String status = 'OPEN',
  bool empty = false,
}) => {
  'id': ticketId,
  'subject': 'Synthetic support request',
  'status': status,
  'createdAt': '2026-12-27T09:00:00Z',
  'updatedAt': '2026-12-27T10:00:00Z',
  'messages': empty
      ? <dynamic>[]
      : [
          {
            'id': 'message-1',
            'role': 'USER',
            'body': 'A synthetic question for this request.',
            'createdAt': '2026-12-27T09:00:00Z',
          },
          {
            'id': 'message-2',
            'role': 'SUPPORT',
            'body': 'A sourced support response.',
            'createdAt': '2026-12-27T10:00:00Z',
          },
        ],
};
Response<dynamic> response(Object? value) => Response<dynamic>(
  requestOptions: RequestOptions(path: 'synthetic'),
  data: value,
);
void main() {
  late Api api;
  late EntrySession owner;
  late GoRouter router;
  late Map<String, dynamic> record;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('owner');
    owner = EntrySession(unlocked: true, id: 'owner');
    api = Api();
    record = ticket();
    getIt.registerSingleton<ApiClient>(api);
    when(() => api.get<dynamic>(any())).thenAnswer((i) async {
      final path = i.positionalArguments.first;
      return response(
        path == '/profile/support'
            ? [
                {
                  'id': id,
                  'subject': record['subject'],
                  'status': record['status'],
                },
              ]
            : path == '/profile/support/$createdId'
            ? ticket(ticketId: createdId)
            : record,
      );
    });
    when(() => api.post<dynamic>(any(), data: any(named: 'data'))).thenAnswer(
      (i) async => response(
        i.positionalArguments.first == '/profile/support'
            ? ticket(ticketId: createdId)
            : record,
      ),
    );
  });
  tearDown(() async {
    await owner.close();
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });
  Finder button(String label) =>
      find.byWidgetPredicate((w) => w is ProfileButton && w.label == label);
  Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is BondeTextField && w.label == label),
    matching: find.byType(TextField),
  );
  Future<void> press(WidgetTester t, String label, {bool settle = true}) async {
    await t.ensureVisible(button(label));
    await t.pumpAndSettle();
    await t.tap(button(label));
    if (settle) {
      await t.pumpAndSettle();
    } else {
      await t.pump();
    }
  }

  Future<void> type(WidgetTester t, String label, String value) async {
    await t.ensureVisible(field(label));
    await t.enterText(field(label), value);
    await t.pumpAndSettle();
  }

  Future<void> mount(
    WidgetTester t, {
    String initial = '/app/profile/support',
    bool settle = true,
  }) async {
    mockImageAssets(t);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('Home destination')),
        ),
        GoRoute(
          path: '/app/profile/support',
          builder: (_, _) => const SupportScreen(),
        ),
        GoRoute(
          path: '/app/profile/support/:ticketId',
          builder: (_, state) => SupportTicketScreen(
            key: ValueKey(state.pathParameters['ticketId']),
            id: state.pathParameters['ticketId']!,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        routerConfig: router,
        builder: (_, child) =>
            BlocProvider<SessionCubit>.value(value: owner.cubit, child: child!),
      ),
    );
    if (settle) {
      await t.pumpAndSettle();
    } else {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> fillContact(
    WidgetTester t, {
    String subject = 'A valid subject',
    String message = 'A valid synthetic request.',
  }) async {
    await press(t, 'Contact support');
    await type(t, 'Subject', subject);
    await type(t, 'How can we help?', message);
  }

  testWidgets('history outage keeps FAQ and contact available', (t) async {
    when(
      () => api.get<dynamic>('/profile/support'),
    ).thenThrow(StateError('Controlled outage'));
    await mount(t);
    expect(find.text('How can we help?'), findsOneWidget);
    expect(button('Contact support'), findsOneWidget);
    expect(find.text('Could not load your requests'), findsOneWidget);
    await press(t, 'Contact support');
    expect(field('Subject'), findsOneWidget);
    verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
  });
  testWidgets(
    'created request opens the returned ticket and Back restores Help',
    (t) async {
      await mount(t);
      await fillContact(t);
      await press(t, 'Send request');
      expect(router.state.uri.path, '/app/profile/support/$createdId');
      expect(find.text(createdId), findsOneWidget);
      verify(
        () => api.post<dynamic>(
          '/profile/support',
          data: {
            'subject': 'A valid subject',
            'message': 'A valid synthetic request.',
          },
        ),
      ).called(1);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(find.text('How can we help?'), findsOneWidget);
      expect(router.state.uri.path, '/app/profile/support');
    },
  );
  for (final subject in [true, false]) {
    testWidgets(
      'overlong ${subject ? 'subject' : 'message'} stays editable without sending',
      (t) async {
        await mount(t);
        await fillContact(
          t,
          subject: subject ? 'S' * 256 : 'Valid subject',
          message: subject ? 'A valid message.' : 'M' * 4001,
        );
        await press(t, 'Send request');
        expect(
          find.text(
            'Use a subject of up to 255 characters and a message of up to 4,000 characters.',
          ),
          findsOneWidget,
        );
        expect(field('Subject'), findsOneWidget);
        verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
      },
    );
  }
  testWidgets(
    'valid Unicode subject limit uses code points without truncating the draft',
    (t) async {
      await mount(t);
      await fillContact(t, subject: '😀' * 255, message: 'Hello');
      await press(t, 'Send request');
      verify(
        () => api.post<dynamic>(
          '/profile/support',
          data: {'subject': '😀' * 255, 'message': 'Hello'},
        ),
      ).called(1);
      expect(router.state.uri.path, '/app/profile/support/$createdId');
    },
  );
  testWidgets('cancelled contact form sends nothing', (t) async {
    await mount(t);
    await fillContact(t);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
    expect(router.state.uri.path, '/app/profile/support');
  });
  testWidgets(
    'missing created identity returns to requests without resending',
    (t) async {
      when(
        () => api.post<dynamic>('/profile/support', data: any(named: 'data')),
      ).thenAnswer((_) async => response(<String, dynamic>{}));
      await mount(t);
      await fillContact(t);
      await press(t, 'Send request');
      expect(router.state.uri.path, '/app/profile/support');
      expect(
        find.text('Support request sent. Refresh your requests to find it.'),
        findsOneWidget,
      );
      verify(
        () => api.post<dynamic>('/profile/support', data: any(named: 'data')),
      ).called(1);
    },
  );
  testWidgets('cold ticket Back leads to Help before Home', (t) async {
    await mount(t, initial: '/app/profile/support/$id');
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('How can we help?'), findsOneWidget);
    expect(router.state.uri.path, '/app/profile/support');
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
  });
  testWidgets('mismatched selected ticket never renders another request', (
    t,
  ) async {
    var mismatch = true;
    when(() => api.get<dynamic>('/profile/support/$id')).thenAnswer(
      (_) async => response(ticket(ticketId: mismatch ? createdId : id)),
    );
    await mount(t, initial: '/app/profile/support/$id');
    expect(
      find.text('This support request could not be verified. Reopen support.'),
      findsOneWidget,
    );
    expect(find.text('Synthetic support request'), findsNothing);
    mismatch = false;
    await press(t, 'Try again');
    expect(find.text(id), findsOneWidget);
  });
  testWidgets(
    'reply failure remains visible after snackbar duration and preserves draft',
    (t) async {
      when(
        () => api.post<dynamic>(any(), data: any(named: 'data')),
      ).thenThrow(StateError('Controlled failure'));
      await mount(t, initial: '/app/profile/support/$id');
      await type(t, 'Reply to support', 'A retained follow-up.');
      await press(t, 'Send reply');
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(
        find.text('Unable to complete this request. Please try again.'),
        findsOneWidget,
      );
      expect(
        t.widget<TextField>(field('Reply to support')).controller!.text,
        'A retained follow-up.',
      );
      expect(t.widget<TextField>(field('Reply to support')).enabled, isTrue);
    },
  );
  testWidgets(
    'reply success remains distinct from refresh failure and retry never resends',
    (t) async {
      var posted = false, recover = false;
      when(
        () => api.post<dynamic>(
          '/profile/support/$id/messages',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async {
        posted = true;
        return response(record);
      });
      when(() => api.get<dynamic>('/profile/support/$id')).thenAnswer((
        _,
      ) async {
        if (posted && !recover) throw StateError('Controlled read failure');
        return response(record);
      });
      await mount(t, initial: '/app/profile/support/$id');
      await type(t, 'Reply to support', 'A sent follow-up.');
      await press(t, 'Send reply');
      expect(find.text('Reply sent.'), findsOneWidget);
      expect(
        t.widget<TextField>(field('Reply to support')).controller!.text,
        isEmpty,
      );
      expect(button('Try again'), findsOneWidget);
      recover = true;
      await press(t, 'Try again');
      verify(
        () => api.post<dynamic>(
          '/profile/support/$id/messages',
          data: {'message': 'A sent follow-up.'},
        ),
      ).called(1);
    },
  );
  testWidgets(
    'repeated send stays single flight and freezes the submitted draft',
    (t) async {
      final pending = Completer<Response<dynamic>>();
      when(
        () => api.post<dynamic>(
          '/profile/support/$id/messages',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) => pending.future);
      await mount(t, initial: '/app/profile/support/$id');
      await type(t, 'Reply to support', 'One follow-up.');
      await t.ensureVisible(button('Send reply'));
      await t.pumpAndSettle();
      await t.tap(button('Send reply'));
      await t.tap(button('Send reply'));
      await t.pump();
      expect(t.widget<TextField>(field('Reply to support')).enabled, isFalse);
      verify(
        () => api.post<dynamic>(
          '/profile/support/$id/messages',
          data: {'message': 'One follow-up.'},
        ),
      ).called(1);
      pending.complete(response(record));
      await t.pumpAndSettle();
    },
  );
  for (final status in ['RESOLVED', 'UNKNOWN']) {
    testWidgets('$status request cannot send a reply', (t) async {
      record = ticket(status: status);
      await mount(t, initial: '/app/profile/support/$id');
      expect(button('Send reply'), findsNothing);
      if (status == 'RESOLVED') {
        await press(t, 'Contact support');
        expect(field('Subject'), findsOneWidget);
      } else {
        expect(
          find.text(
            'The request status is unavailable. Refresh before replying.',
          ),
          findsOneWidget,
        );
      }
      verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
    });
  }
  testWidgets('empty conversation is explicit and keeps a valid reply entry', (
    t,
  ) async {
    record = ticket(empty: true);
    await mount(t, initial: '/app/profile/support/$id');
    expect(find.text('No messages in this request yet.'), findsOneWidget);
    expect(button('Send reply'), findsOneWidget);
  });
  testWidgets('same-account revision retires an unfinished ticket read', (
    t,
  ) async {
    final pending = Completer<Response<dynamic>>();
    when(
      () => api.get<dynamic>('/profile/support/$id'),
    ).thenAnswer((_) => pending.future);
    await mount(t, initial: '/app/profile/support/$id', settle: false);
    owner.revision++;
    owner.events.add(owner.state);
    await t.pump();
    pending.complete(response(record));
    await t.pumpAndSettle();
    expect(
      find.text('Your session changed. Reopen Profile to continue.'),
      findsOneWidget,
    );
    expect(find.text('Synthetic support request'), findsNothing);
  });
  testWidgets(
    'account replacement removes contact draft and blocks late handoff',
    (t) async {
      final pending = Completer<Response<dynamic>>();
      when(
        () => api.post<dynamic>('/profile/support', data: any(named: 'data')),
      ).thenAnswer((_) => pending.future);
      await mount(t);
      await fillContact(t, subject: 'Private old-account draft');
      await press(t, 'Send request', settle: false);
      owner.replace(id: 'other-account');
      await t.pump();
      await t.pump();
      expect(
        find.text(
          'Your session changed. Close this form and reopen support to continue.',
        ),
        findsOneWidget,
      );
      expect(field('Subject'), findsNothing);
      pending.complete(response(ticket(ticketId: createdId)));
      await t.pumpAndSettle();
      expect(router.state.uri.path, '/app/profile/support');
      verifyNever(() => api.get<dynamic>('/profile/support/$createdId'));
    },
  );
}
