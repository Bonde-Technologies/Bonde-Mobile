import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/kyc/data/kyc_repository.dart';
import 'package:bonde/features/kyc/data/kyc_status.dart';
import 'package:bonde/features/kyc/kyc_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockKycRepository extends Mock implements KycRepository {}

class _MockLoggingService extends Mock implements LoggingService {}

const KycStatus _pending = KycStatus(
  status: 'PENDING',
  bvnVerified: false,
  ninVerified: false,
  identityVerified: false,
);

const KycStatus _verified = KycStatus(
  status: 'VERIFIED',
  bvnVerified: true,
  ninVerified: false,
  identityVerified: true,
);

void main() {
  late _MockKycRepository repository;
  late _MockLoggingService log;
  late KycCubit cubit;

  setUp(() {
    repository = _MockKycRepository();
    log = _MockLoggingService();
    cubit = KycCubit(repository, log);
    when(() => log.error(any(), any(), any())).thenReturn(null);
  });

  tearDown(() async => cubit.close());

  test('load emits the fetched status', () async {
    when(repository.status).thenAnswer((_) async => _pending);

    await cubit.load();

    final state = cubit.state;
    expect(state, isA<KycLoaded>());
    expect((state as KycLoaded).status, _pending);
  });

  test('load surfaces an ApiFailure', () async {
    when(repository.status).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );

    await cubit.load();

    expect(cubit.state, isA<KycFailure>());
    expect((cubit.state as KycFailure).failure.message, 'offline');
  });

  test('submit marks verified on success', () async {
    when(repository.status).thenAnswer((_) async => _pending);
    when(
      () => repository.verify(
        bvn: any(named: 'bvn'),
        nin: any(named: 'nin'),
      ),
    ).thenAnswer((_) async => _verified);
    await cubit.load();

    await cubit.submit(bvn: '12345678901', nin: '98765432109');

    final state = cubit.state;
    expect(state, isA<KycLoaded>());
    expect((state as KycLoaded).status.identityVerified, isTrue);
    expect(state.error, isNull);
    expect(state.submitting, isFalse);
  });

  test(
    'submit keeps the previous status with an inline error on rejection',
    () async {
      when(repository.status).thenAnswer((_) async => _pending);
      when(
        () => repository.verify(
          bvn: any(named: 'bvn'),
          nin: any(named: 'nin'),
        ),
      ).thenThrow(
        const ApiFailure(kind: FailureKind.server, message: 'BVN not found'),
      );
      await cubit.load();

      await cubit.submit(bvn: '12345678901', nin: '98765432109');

      final state = cubit.state as KycLoaded;
      expect(state.status, _pending);
      expect(state.error, 'BVN not found');
      expect(state.submitting, isFalse);
    },
  );
}
