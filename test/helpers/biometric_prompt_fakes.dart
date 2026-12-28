import 'dart:async';
import 'package:bonde/core/services/biometric_service.dart';
import 'biometric_capability_fakes.dart';
export 'biometric_capability_fakes.dart' show SyntheticApi;

class PromptTestService
    implements
        BiometricService,
        DetailedBiometricService,
        BiometricPromptService {
  final replies = <Completer<BiometricOutcome>>[];
  Future<BiometricCapability>? capabilityReply;
  int stops = 0, writes = 0, checks = 0;
  int get prompts => replies.length;
  @override
  Future<BiometricCapability> checkCapability() async {
    checks++;
    return capabilityReply ??
        const BiometricCapability(modalities: {BiometricModality.device});
  }

  @override
  BiometricPrompt beginPrompt({required String reason}) => BiometricPrompt(
    operation: () => verify(reason: reason),
    onCancel: () async {
      stops++;
    },
  );
  @override
  Future<BiometricOutcome> verify({required String reason}) {
    final reply = Completer<BiometricOutcome>();
    replies.add(reply);
    return reply.future;
  }

  void complete([BiometricIssue? issue]) {
    replies.last.complete(
      issue == null
          ? const BiometricOutcome.success()
          : BiometricOutcome.failure(issue),
    );
  }

  void finishPending() {
    for (final reply in replies) {
      if (!reply.isCompleted) {
        reply.complete(const BiometricOutcome.failure(BiometricIssue.canceled));
      }
    }
  }

  @override
  Future<bool> isBiometricAvailable() async => (await checkCapability()).ready;
  @override
  Future<bool> authenticate({required String reason}) async =>
      (await verify(reason: reason)).succeeded;
  @override
  Future<bool> isBiometricEnabled() async => false;
  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    writes++;
  }
}

// Keep the network mock as inert as the capability tests.
SyntheticApi promptApi() => SyntheticApi();
