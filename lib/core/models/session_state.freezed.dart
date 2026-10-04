// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SessionState()';
}


}

/// @nodoc
class $SessionStateCopyWith<$Res>  {
$SessionStateCopyWith(SessionState _, $Res Function(SessionState) __);
}


/// Adds pattern-matching-related methods to [SessionState].
extension SessionStatePatterns on SessionState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( SessionUnknown value)?  unknown,TResult Function( SessionLoggedOut value)?  loggedOut,TResult Function( SessionAuthenticated value)?  authenticated,TResult Function( SessionExpired value)?  sessionExpired,TResult Function( SessionHydrationFailed value)?  hydrationFailed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case SessionUnknown() when unknown != null:
return unknown(_that);case SessionLoggedOut() when loggedOut != null:
return loggedOut(_that);case SessionAuthenticated() when authenticated != null:
return authenticated(_that);case SessionExpired() when sessionExpired != null:
return sessionExpired(_that);case SessionHydrationFailed() when hydrationFailed != null:
return hydrationFailed(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( SessionUnknown value)  unknown,required TResult Function( SessionLoggedOut value)  loggedOut,required TResult Function( SessionAuthenticated value)  authenticated,required TResult Function( SessionExpired value)  sessionExpired,required TResult Function( SessionHydrationFailed value)  hydrationFailed,}){
final _that = this;
switch (_that) {
case SessionUnknown():
return unknown(_that);case SessionLoggedOut():
return loggedOut(_that);case SessionAuthenticated():
return authenticated(_that);case SessionExpired():
return sessionExpired(_that);case SessionHydrationFailed():
return hydrationFailed(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( SessionUnknown value)?  unknown,TResult? Function( SessionLoggedOut value)?  loggedOut,TResult? Function( SessionAuthenticated value)?  authenticated,TResult? Function( SessionExpired value)?  sessionExpired,TResult? Function( SessionHydrationFailed value)?  hydrationFailed,}){
final _that = this;
switch (_that) {
case SessionUnknown() when unknown != null:
return unknown(_that);case SessionLoggedOut() when loggedOut != null:
return loggedOut(_that);case SessionAuthenticated() when authenticated != null:
return authenticated(_that);case SessionExpired() when sessionExpired != null:
return sessionExpired(_that);case SessionHydrationFailed() when hydrationFailed != null:
return hydrationFailed(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  unknown,TResult Function()?  loggedOut,TResult Function( AuthSessionData session,  AuthUserData? user,  bool passcodeUnlocked,  bool isRestoredSession)?  authenticated,TResult Function()?  sessionExpired,TResult Function()?  hydrationFailed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case SessionUnknown() when unknown != null:
return unknown();case SessionLoggedOut() when loggedOut != null:
return loggedOut();case SessionAuthenticated() when authenticated != null:
return authenticated(_that.session,_that.user,_that.passcodeUnlocked,_that.isRestoredSession);case SessionExpired() when sessionExpired != null:
return sessionExpired();case SessionHydrationFailed() when hydrationFailed != null:
return hydrationFailed();case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  unknown,required TResult Function()  loggedOut,required TResult Function( AuthSessionData session,  AuthUserData? user,  bool passcodeUnlocked,  bool isRestoredSession)  authenticated,required TResult Function()  sessionExpired,required TResult Function()  hydrationFailed,}) {final _that = this;
switch (_that) {
case SessionUnknown():
return unknown();case SessionLoggedOut():
return loggedOut();case SessionAuthenticated():
return authenticated(_that.session,_that.user,_that.passcodeUnlocked,_that.isRestoredSession);case SessionExpired():
return sessionExpired();case SessionHydrationFailed():
return hydrationFailed();}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  unknown,TResult? Function()?  loggedOut,TResult? Function( AuthSessionData session,  AuthUserData? user,  bool passcodeUnlocked,  bool isRestoredSession)?  authenticated,TResult? Function()?  sessionExpired,TResult? Function()?  hydrationFailed,}) {final _that = this;
switch (_that) {
case SessionUnknown() when unknown != null:
return unknown();case SessionLoggedOut() when loggedOut != null:
return loggedOut();case SessionAuthenticated() when authenticated != null:
return authenticated(_that.session,_that.user,_that.passcodeUnlocked,_that.isRestoredSession);case SessionExpired() when sessionExpired != null:
return sessionExpired();case SessionHydrationFailed() when hydrationFailed != null:
return hydrationFailed();case _:
  return null;

}
}

}

/// @nodoc


class SessionUnknown implements SessionState {
  const SessionUnknown();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionUnknown);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SessionState.unknown()';
}


}




/// @nodoc


class SessionLoggedOut implements SessionState {
  const SessionLoggedOut();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionLoggedOut);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SessionState.loggedOut()';
}


}




/// @nodoc


class SessionAuthenticated implements SessionState {
  const SessionAuthenticated({required this.session, this.user, this.passcodeUnlocked = false, this.isRestoredSession = true});
  

 final  AuthSessionData session;
 final  AuthUserData? user;
@JsonKey() final  bool passcodeUnlocked;
@JsonKey() final  bool isRestoredSession;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionAuthenticatedCopyWith<SessionAuthenticated> get copyWith => _$SessionAuthenticatedCopyWithImpl<SessionAuthenticated>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionAuthenticated&&(identical(other.session, session) || other.session == session)&&(identical(other.user, user) || other.user == user)&&(identical(other.passcodeUnlocked, passcodeUnlocked) || other.passcodeUnlocked == passcodeUnlocked)&&(identical(other.isRestoredSession, isRestoredSession) || other.isRestoredSession == isRestoredSession));
}


@override
int get hashCode => Object.hash(runtimeType,session,user,passcodeUnlocked,isRestoredSession);

@override
String toString() {
  return 'SessionState.authenticated(session: $session, user: $user, passcodeUnlocked: $passcodeUnlocked, isRestoredSession: $isRestoredSession)';
}


}

/// @nodoc
abstract mixin class $SessionAuthenticatedCopyWith<$Res> implements $SessionStateCopyWith<$Res> {
  factory $SessionAuthenticatedCopyWith(SessionAuthenticated value, $Res Function(SessionAuthenticated) _then) = _$SessionAuthenticatedCopyWithImpl;
@useResult
$Res call({
 AuthSessionData session, AuthUserData? user, bool passcodeUnlocked, bool isRestoredSession
});




}
/// @nodoc
class _$SessionAuthenticatedCopyWithImpl<$Res>
    implements $SessionAuthenticatedCopyWith<$Res> {
  _$SessionAuthenticatedCopyWithImpl(this._self, this._then);

  final SessionAuthenticated _self;
  final $Res Function(SessionAuthenticated) _then;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? session = null,Object? user = freezed,Object? passcodeUnlocked = null,Object? isRestoredSession = null,}) {
  return _then(SessionAuthenticated(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as AuthSessionData,user: freezed == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as AuthUserData?,passcodeUnlocked: null == passcodeUnlocked ? _self.passcodeUnlocked : passcodeUnlocked // ignore: cast_nullable_to_non_nullable
as bool,isRestoredSession: null == isRestoredSession ? _self.isRestoredSession : isRestoredSession // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class SessionExpired implements SessionState {
  const SessionExpired();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionExpired);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SessionState.sessionExpired()';
}


}




/// @nodoc


class SessionHydrationFailed implements SessionState {
  const SessionHydrationFailed();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionHydrationFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SessionState.hydrationFailed()';
}


}




// dart format on
