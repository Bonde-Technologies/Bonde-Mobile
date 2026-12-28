import 'package:flutter/widgets.dart';
import '../../../core/models/session_state.dart';
import '../../auth/presentation/session_cubit.dart';
import 'profile_actions.dart';

/// Bound before navigation; native selection cannot adopt a replacement login.
class ProfileMediaLease {
  ProfileMediaLease(this.context) : session = profileSession(context) {
    revision = session?.enrollmentRevision;
    final value = session?.state;
    account = value is SessionAuthenticated ? value.user?.id : null;
  }
  final BuildContext context;
  final SessionCubit? session;
  late final int? revision;
  late final String? account;
  Stream<SessionState>? get changes => session?.stream;
  bool get active {
    final value = session?.state;
    return context.mounted &&
        session?.isClosed == false &&
        revision == session?.enrollmentRevision &&
        account != null &&
        value is SessionAuthenticated &&
        value.user?.id == account &&
        value.user?.isEmailVerified == true &&
        value.passcodeSet == true &&
        (!value.isRestoredSession || value.passcodeUnlocked);
  }
}
