import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockVerificationApi extends Mock implements ApiClient {}

class MockVerificationSession extends Mock implements SessionCubit {}

void main() {
  for (final phone in [false, true]) {
    test(
      '${phone ? 'phone' : 'email'} confirmed verification requires fail-closed profile refresh before handing off',
      () async {
        final api = MockVerificationApi();
        final session = MockVerificationSession();
        SessionState state = SessionState.authenticated(
          session: AuthSessionData(
            accessToken: 'synthetic-access',
            refreshToken: 'synthetic-refresh',
            expiry: DateTime(2099),
          ),
          user: const AuthUserData(
            id: 'synthetic-user',
            email: 'audit@example.com',
          ),
        );
        when(() => session.state).thenAnswer((_) => state);
        when(
          () => api.post<dynamic>(any(), data: any(named: 'data')),
        ).thenAnswer(
          (_) async => Response<dynamic>(
            requestOptions: RequestOptions(path: '/offline'),
            data: <String, dynamic>{'verified': true},
            statusCode: 200,
          ),
        );
        when(() => session.refreshProfileNow(failClosed: true)).thenAnswer((
          _,
        ) async {
          state = const SessionState.loggedOut();
        });
        final bloc = AuthBloc(api: api, session: session);
        final states = <AuthState>[];
        final sub = bloc.stream.listen(states.add);
        bloc.add(
          phone
              ? const AuthVerifyPhoneOtpRequested(
                  phone: '+2348123456789',
                  otp: '820156',
                )
              : const AuthVerifyEmailRequested(
                  email: 'audit@example.com',
                  token: 'synthetic-ticket',
                  otp: '8201',
                ),
        );
        await bloc.stream.firstWhere(
          (s) => s is AuthSuccess || s is AuthEmailVerified,
        );
        verify(() => session.refreshProfileNow(failClosed: true)).called(1);
        expect(bloc.hasActiveSession, isFalse);
        expect(states.whereType<AuthFailure>(), isEmpty);
        await sub.cancel();
        await bloc.close();
      },
    );
  }
}
