import 'dart:async';

/// A captured account and, for an action, its originating route/session intent.
/// Every await in a multi-request operation must recheck this scope.
class ProfileRequestScope {
  ProfileRequestScope(this.isCurrent, {this.account});
  final bool Function() isCurrent;
  final String? account;
  static final _key = Object();
  static ProfileRequestScope? get current =>
      Zone.current[_key] as ProfileRequestScope?;
  void check() {
    if (!isCurrent()) {
      throw const ProfileRequestRetired();
    }
  }

  Future<T> run<T>(Future<T> Function() action) async =>
      await runZoned(action, zoneValues: {_key: this});
}

class ProfileRequestRetired implements Exception {
  const ProfileRequestRetired();
}
