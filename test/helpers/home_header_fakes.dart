import 'dart:async';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/data/home_repository.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';
import 'package:mocktail/mocktail.dart';
import 'fake_push_service.dart';

class HeaderRepository extends Mock implements HomeRepository {}

class HeaderLog extends Mock implements LoggingService {}

class HeaderPush extends FakePushService {
  Completer<bool>? permission;
  int checks = 0;
  @override
  Future<bool> checkPermission() async {
    checks++;
    return permission == null ? true : await permission!.future;
  }
}

class HomeHeaderFixture {
  HomeHeaderFixture({
    String name = 'Ada Lovelace',
    String amount = '125000.50',
    bool phone = true,
    bool identity = true,
    bool email = true,
    bool? active = true,
  }) {
    profile = UserProfile(
      fullName: name,
      email: 'fixture@example.com',
      emailVerified: email,
      phoneVerified: phone,
      identityVerified: identity,
    );
    balance = WalletBalance(balance: amount, currency: 'NGN', isActive: active);
    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(repository.wallet).thenAnswer((_) async {
      await walletGate?.future;
      if (fail) {
        throw const ApiFailure(
          kind: FailureKind.network,
          message: 'Controlled offline',
        );
      }
      return balance;
    });
    when(repository.profile).thenAnswer((_) async {
      if (fail) {
        throw const ApiFailure(
          kind: FailureKind.network,
          message: 'Controlled offline',
        );
      }
      return profile;
    });
    when(repository.recentTransactions).thenAnswer((_) async {
      if (fail) {
        throw const ApiFailure(
          kind: FailureKind.network,
          message: 'Controlled offline',
        );
      }
      return <HomeTransaction>[];
    });
    when(repository.cardSpend).thenAnswer((_) async {
      if (fail) {
        throw const ApiFailure(
          kind: FailureKind.network,
          message: 'Controlled offline',
        );
      }
      return CardSpend.none;
    });
    cubit = HomeCubit(repository, log);
  }
  final repository = HeaderRepository();
  final log = HeaderLog();
  final push = HeaderPush();
  late HomeCubit cubit;
  late UserProfile profile;
  late WalletBalance balance;
  Completer<void>? walletGate;
  bool fail = false;
}
