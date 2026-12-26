import 'dart:async';
import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

class ControlledAuth extends LocalAuthentication {
  final replies = <Completer<bool>>[];
  Completer<bool>? stopReply;
  int stops = 0;
  bool failStop = false;
  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) {
    expect(biometricOnly, isTrue);
    expect(persistAcrossBackgrounding, isFalse);
    final reply = Completer<bool>();
    replies.add(reply);
    return reply.future;
  }

  @override
  Future<bool> stopAuthentication() async {
    stops++;
    if (failStop) throw StateError('Synthetic stop error');
    return stopReply?.future ?? Future.value(true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LocalAuthBiometricService service(ControlledAuth auth) =>
      LocalAuthBiometricService.withAuthentication(
        const FlutterSecureStorage(),
        auth,
      );
  test(
    'owned cancellation settles once and retains native ownership until auth and stop settle',
    () async {
      final a = ControlledAuth()..stopReply = Completer<bool>();
      final b = ControlledAuth();
      final s = service(a), other = service(b);
      final prompt = s.beginPrompt(reason: 'First');
      expect(a.replies.length, 1);
      expect(BiometricService.isAuthenticating, isTrue);
      final duplicate = other.beginPrompt(reason: 'Duplicate');
      expect((await duplicate.result).issue, BiometricIssue.busy);
      await duplicate.cancel();
      expect(a.stops, 0);
      expect(b.stops, 0);
      final stopping = prompt.cancel();
      final twice = prompt.cancel();
      expect(identical(stopping, twice), isTrue);
      expect(a.stops, 1);
      expect((await prompt.result).issue, BiometricIssue.canceled);
      a.replies.single.complete(true);
      await Future<void>.delayed(Duration.zero);
      expect(BiometricService.isAuthenticating, isFalse);
      expect(AppProcessing.instance.isProcessing, isFalse);
      expect(
        (await other.beginPrompt(reason: 'Still stopping').result).issue,
        BiometricIssue.busy,
      );
      a.stopReply!.complete(true);
      await stopping;
      await Future<void>.delayed(Duration.zero);
      expect(BiometricService.isAuthenticating, isFalse);
      expect(AppProcessing.instance.isProcessing, isFalse);
      final next = other.beginPrompt(reason: 'Next');
      await prompt.cancel();
      expect(b.stops, 0);
      b.replies.single.complete(true);
      expect((await next.result).succeeded, isTrue);
      expect(BiometricService.isAuthenticating, isFalse);
    },
  );
  test(
    'failed native stop cannot grant a late successful reply or release ownership early',
    () async {
      final a = ControlledAuth()..failStop = true;
      final s = service(a);
      final p = s.beginPrompt(reason: 'Test');
      await p.cancel();
      expect((await p.result).issue, BiometricIssue.canceled);
      expect(BiometricService.isAuthenticating, isFalse);
      expect(
        (await s.beginPrompt(reason: 'Cleanup still owned').result).issue,
        BiometricIssue.busy,
      );
      a.replies.single.complete(true);
      await Future<void>.delayed(Duration.zero);
      expect((await p.result).succeeded, isFalse);
      expect(BiometricService.isAuthenticating, isFalse);
    },
  );
  test(
    'acknowledged stop releases ownership even if old auth never replies; late old success cannot affect the next prompt',
    () async {
      final a = ControlledAuth(), b = ControlledAuth();
      final old = service(a).beginPrompt(reason: 'Old');
      await old.cancel();
      expect((await old.result).issue, BiometricIssue.canceled);
      final nextService = service(b);
      final next = nextService.beginPrompt(reason: 'Next');
      expect(b.replies, hasLength(1));
      expect(BiometricService.isAuthenticating, isTrue);
      // Some platforms never reply. Also tolerate a reply after the next start.
      a.replies.single.complete(true);
      await Future<void>.delayed(Duration.zero);
      expect(BiometricService.isAuthenticating, isTrue);
      expect(
        (await service(a).beginPrompt(reason: 'Duplicate').result).issue,
        BiometricIssue.busy,
      );
      await old.cancel();
      expect(b.stops, 0);
      b.replies.single.complete(true);
      expect((await next.result).succeeded, isTrue);
      expect(BiometricService.isAuthenticating, isFalse);
      expect(AppProcessing.instance.isProcessing, isFalse);
    },
  );
  test(
    'a negative stop acknowledgement retains ownership until auth settles',
    () async {
      final a = ControlledAuth()..stopReply = Completer<bool>();
      final s = service(a);
      final p = s.beginPrompt(reason: 'Old');
      final canceled = p.cancel();
      a.stopReply!.complete(false);
      await canceled;
      expect(
        (await s.beginPrompt(reason: 'Still active').result).issue,
        BiometricIssue.busy,
      );
      a.replies.single.complete(false);
      await Future<void>.delayed(Duration.zero);
      final next = s.beginPrompt(reason: 'Next');
      expect(a.replies, hasLength(2));
      a.replies.last.complete(true);
      expect((await next.result).succeeded, isTrue);
    },
  );
  test('settled or busy handle never stops a later native prompt', () async {
    final a = ControlledAuth();
    final s = service(a);
    final first = s.beginPrompt(reason: 'First');
    a.replies[0].complete(false);
    expect((await first.result).issue, BiometricIssue.notRecognized);
    final next = s.beginPrompt(reason: 'Next');
    await first.cancel();
    expect(a.stops, 0);
    a.replies[1].complete(true);
    expect((await next.result).succeeded, isTrue);
  });
  test(
    'cancel before an operation exception stays canceled and releases processing',
    () async {
      final a = ControlledAuth();
      final p = service(a).beginPrompt(reason: 'Test');
      await p.cancel();
      a.replies.single.completeError(StateError('Late platform failure'));
      await Future<void>.delayed(Duration.zero);
      expect((await p.result).issue, BiometricIssue.canceled);
      expect(BiometricService.isAuthenticating, isFalse);
      expect(AppProcessing.instance.isProcessing, isFalse);
    },
  );
}
