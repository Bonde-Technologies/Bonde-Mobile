// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HomeTransaction {

 String get id; HomeTransactionType get type; HomeTransactionStatus get status; HomeApprovalStatus get approvalStatus;/// Fixed 2-decimal string — format with `MoneyFormatter`, never parse.
 String get amount; String get currency; DateTime get createdAt; String? get description; bool get isIncoming;
/// Create a copy of HomeTransaction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeTransactionCopyWith<HomeTransaction> get copyWith => _$HomeTransactionCopyWithImpl<HomeTransaction>(this as HomeTransaction, _$identity);

  /// Serializes this HomeTransaction to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeTransaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.status, status) || other.status == status)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.description, description) || other.description == description)&&(identical(other.isIncoming, isIncoming) || other.isIncoming == isIncoming));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,type,status,approvalStatus,amount,currency,createdAt,description,isIncoming);

@override
String toString() {
  return 'HomeTransaction(id: $id, type: $type, status: $status, approvalStatus: $approvalStatus, amount: $amount, currency: $currency, createdAt: $createdAt, description: $description, isIncoming: $isIncoming)';
}


}

/// @nodoc
abstract mixin class $HomeTransactionCopyWith<$Res>  {
  factory $HomeTransactionCopyWith(HomeTransaction value, $Res Function(HomeTransaction) _then) = _$HomeTransactionCopyWithImpl;
@useResult
$Res call({
 String id, HomeTransactionType type, HomeTransactionStatus status, HomeApprovalStatus approvalStatus, String amount, String currency, DateTime createdAt, String? description, bool isIncoming
});




}
/// @nodoc
class _$HomeTransactionCopyWithImpl<$Res>
    implements $HomeTransactionCopyWith<$Res> {
  _$HomeTransactionCopyWithImpl(this._self, this._then);

  final HomeTransaction _self;
  final $Res Function(HomeTransaction) _then;

/// Create a copy of HomeTransaction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? status = null,Object? approvalStatus = null,Object? amount = null,Object? currency = null,Object? createdAt = null,Object? description = freezed,Object? isIncoming = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as HomeTransactionType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HomeTransactionStatus,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as HomeApprovalStatus,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isIncoming: null == isIncoming ? _self.isIncoming : isIncoming // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [HomeTransaction].
extension HomeTransactionPatterns on HomeTransaction {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HomeTransaction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeTransaction() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HomeTransaction value)  $default,){
final _that = this;
switch (_that) {
case _HomeTransaction():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HomeTransaction value)?  $default,){
final _that = this;
switch (_that) {
case _HomeTransaction() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  HomeTransactionType type,  HomeTransactionStatus status,  HomeApprovalStatus approvalStatus,  String amount,  String currency,  DateTime createdAt,  String? description,  bool isIncoming)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeTransaction() when $default != null:
return $default(_that.id,_that.type,_that.status,_that.approvalStatus,_that.amount,_that.currency,_that.createdAt,_that.description,_that.isIncoming);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  HomeTransactionType type,  HomeTransactionStatus status,  HomeApprovalStatus approvalStatus,  String amount,  String currency,  DateTime createdAt,  String? description,  bool isIncoming)  $default,) {final _that = this;
switch (_that) {
case _HomeTransaction():
return $default(_that.id,_that.type,_that.status,_that.approvalStatus,_that.amount,_that.currency,_that.createdAt,_that.description,_that.isIncoming);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  HomeTransactionType type,  HomeTransactionStatus status,  HomeApprovalStatus approvalStatus,  String amount,  String currency,  DateTime createdAt,  String? description,  bool isIncoming)?  $default,) {final _that = this;
switch (_that) {
case _HomeTransaction() when $default != null:
return $default(_that.id,_that.type,_that.status,_that.approvalStatus,_that.amount,_that.currency,_that.createdAt,_that.description,_that.isIncoming);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HomeTransaction extends HomeTransaction {
  const _HomeTransaction({required this.id, required this.type, required this.status, required this.approvalStatus, required this.amount, required this.currency, required this.createdAt, this.description, this.isIncoming = false}): super._();
  factory _HomeTransaction.fromJson(Map<String, dynamic> json) => _$HomeTransactionFromJson(json);

@override final  String id;
@override final  HomeTransactionType type;
@override final  HomeTransactionStatus status;
@override final  HomeApprovalStatus approvalStatus;
/// Fixed 2-decimal string — format with `MoneyFormatter`, never parse.
@override final  String amount;
@override final  String currency;
@override final  DateTime createdAt;
@override final  String? description;
@override@JsonKey() final  bool isIncoming;

/// Create a copy of HomeTransaction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeTransactionCopyWith<_HomeTransaction> get copyWith => __$HomeTransactionCopyWithImpl<_HomeTransaction>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HomeTransactionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeTransaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.status, status) || other.status == status)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.description, description) || other.description == description)&&(identical(other.isIncoming, isIncoming) || other.isIncoming == isIncoming));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,type,status,approvalStatus,amount,currency,createdAt,description,isIncoming);

@override
String toString() {
  return 'HomeTransaction(id: $id, type: $type, status: $status, approvalStatus: $approvalStatus, amount: $amount, currency: $currency, createdAt: $createdAt, description: $description, isIncoming: $isIncoming)';
}


}

/// @nodoc
abstract mixin class _$HomeTransactionCopyWith<$Res> implements $HomeTransactionCopyWith<$Res> {
  factory _$HomeTransactionCopyWith(_HomeTransaction value, $Res Function(_HomeTransaction) _then) = __$HomeTransactionCopyWithImpl;
@override @useResult
$Res call({
 String id, HomeTransactionType type, HomeTransactionStatus status, HomeApprovalStatus approvalStatus, String amount, String currency, DateTime createdAt, String? description, bool isIncoming
});




}
/// @nodoc
class __$HomeTransactionCopyWithImpl<$Res>
    implements _$HomeTransactionCopyWith<$Res> {
  __$HomeTransactionCopyWithImpl(this._self, this._then);

  final _HomeTransaction _self;
  final $Res Function(_HomeTransaction) _then;

/// Create a copy of HomeTransaction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? status = null,Object? approvalStatus = null,Object? amount = null,Object? currency = null,Object? createdAt = null,Object? description = freezed,Object? isIncoming = null,}) {
  return _then(_HomeTransaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as HomeTransactionType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HomeTransactionStatus,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as HomeApprovalStatus,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isIncoming: null == isIncoming ? _self.isIncoming : isIncoming // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$WalletBalance {

 String get balance; String get currency; bool? get isActive;
/// Create a copy of WalletBalance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletBalanceCopyWith<WalletBalance> get copyWith => _$WalletBalanceCopyWithImpl<WalletBalance>(this as WalletBalance, _$identity);

  /// Serializes this WalletBalance to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletBalance&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,balance,currency,isActive);

@override
String toString() {
  return 'WalletBalance(balance: $balance, currency: $currency, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class $WalletBalanceCopyWith<$Res>  {
  factory $WalletBalanceCopyWith(WalletBalance value, $Res Function(WalletBalance) _then) = _$WalletBalanceCopyWithImpl;
@useResult
$Res call({
 String balance, String currency, bool? isActive
});




}
/// @nodoc
class _$WalletBalanceCopyWithImpl<$Res>
    implements $WalletBalanceCopyWith<$Res> {
  _$WalletBalanceCopyWithImpl(this._self, this._then);

  final WalletBalance _self;
  final $Res Function(WalletBalance) _then;

/// Create a copy of WalletBalance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? balance = null,Object? currency = null,Object? isActive = freezed,}) {
  return _then(_self.copyWith(
balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,isActive: freezed == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletBalance].
extension WalletBalancePatterns on WalletBalance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletBalance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletBalance() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletBalance value)  $default,){
final _that = this;
switch (_that) {
case _WalletBalance():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletBalance value)?  $default,){
final _that = this;
switch (_that) {
case _WalletBalance() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String balance,  String currency,  bool? isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletBalance() when $default != null:
return $default(_that.balance,_that.currency,_that.isActive);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String balance,  String currency,  bool? isActive)  $default,) {final _that = this;
switch (_that) {
case _WalletBalance():
return $default(_that.balance,_that.currency,_that.isActive);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String balance,  String currency,  bool? isActive)?  $default,) {final _that = this;
switch (_that) {
case _WalletBalance() when $default != null:
return $default(_that.balance,_that.currency,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WalletBalance extends WalletBalance {
  const _WalletBalance({required this.balance, required this.currency, this.isActive}): super._();
  factory _WalletBalance.fromJson(Map<String, dynamic> json) => _$WalletBalanceFromJson(json);

@override final  String balance;
@override final  String currency;
@override final  bool? isActive;

/// Create a copy of WalletBalance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletBalanceCopyWith<_WalletBalance> get copyWith => __$WalletBalanceCopyWithImpl<_WalletBalance>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WalletBalanceToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletBalance&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,balance,currency,isActive);

@override
String toString() {
  return 'WalletBalance(balance: $balance, currency: $currency, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$WalletBalanceCopyWith<$Res> implements $WalletBalanceCopyWith<$Res> {
  factory _$WalletBalanceCopyWith(_WalletBalance value, $Res Function(_WalletBalance) _then) = __$WalletBalanceCopyWithImpl;
@override @useResult
$Res call({
 String balance, String currency, bool? isActive
});




}
/// @nodoc
class __$WalletBalanceCopyWithImpl<$Res>
    implements _$WalletBalanceCopyWith<$Res> {
  __$WalletBalanceCopyWithImpl(this._self, this._then);

  final _WalletBalance _self;
  final $Res Function(_WalletBalance) _then;

/// Create a copy of WalletBalance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? balance = null,Object? currency = null,Object? isActive = freezed,}) {
  return _then(_WalletBalance(
balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,isActive: freezed == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$UserProfile {

 String get fullName; String get email; bool get emailVerified; bool get phoneVerified; bool get bvnVerified; bool get ninVerified; bool get identityVerified; String? get phone; String? get avatarUrl; DateTime? get onboardingCompletedAt;
/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserProfileCopyWith<UserProfile> get copyWith => _$UserProfileCopyWithImpl<UserProfile>(this as UserProfile, _$identity);

  /// Serializes this UserProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserProfile&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.email, email) || other.email == email)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.phoneVerified, phoneVerified) || other.phoneVerified == phoneVerified)&&(identical(other.bvnVerified, bvnVerified) || other.bvnVerified == bvnVerified)&&(identical(other.ninVerified, ninVerified) || other.ninVerified == ninVerified)&&(identical(other.identityVerified, identityVerified) || other.identityVerified == identityVerified)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.onboardingCompletedAt, onboardingCompletedAt) || other.onboardingCompletedAt == onboardingCompletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullName,email,emailVerified,phoneVerified,bvnVerified,ninVerified,identityVerified,phone,avatarUrl,onboardingCompletedAt);

@override
String toString() {
  return 'UserProfile(fullName: $fullName, email: $email, emailVerified: $emailVerified, phoneVerified: $phoneVerified, bvnVerified: $bvnVerified, ninVerified: $ninVerified, identityVerified: $identityVerified, phone: $phone, avatarUrl: $avatarUrl, onboardingCompletedAt: $onboardingCompletedAt)';
}


}

/// @nodoc
abstract mixin class $UserProfileCopyWith<$Res>  {
  factory $UserProfileCopyWith(UserProfile value, $Res Function(UserProfile) _then) = _$UserProfileCopyWithImpl;
@useResult
$Res call({
 String fullName, String email, bool emailVerified, bool phoneVerified, bool bvnVerified, bool ninVerified, bool identityVerified, String? phone, String? avatarUrl, DateTime? onboardingCompletedAt
});




}
/// @nodoc
class _$UserProfileCopyWithImpl<$Res>
    implements $UserProfileCopyWith<$Res> {
  _$UserProfileCopyWithImpl(this._self, this._then);

  final UserProfile _self;
  final $Res Function(UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fullName = null,Object? email = null,Object? emailVerified = null,Object? phoneVerified = null,Object? bvnVerified = null,Object? ninVerified = null,Object? identityVerified = null,Object? phone = freezed,Object? avatarUrl = freezed,Object? onboardingCompletedAt = freezed,}) {
  return _then(_self.copyWith(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,phoneVerified: null == phoneVerified ? _self.phoneVerified : phoneVerified // ignore: cast_nullable_to_non_nullable
as bool,bvnVerified: null == bvnVerified ? _self.bvnVerified : bvnVerified // ignore: cast_nullable_to_non_nullable
as bool,ninVerified: null == ninVerified ? _self.ninVerified : ninVerified // ignore: cast_nullable_to_non_nullable
as bool,identityVerified: null == identityVerified ? _self.identityVerified : identityVerified // ignore: cast_nullable_to_non_nullable
as bool,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,onboardingCompletedAt: freezed == onboardingCompletedAt ? _self.onboardingCompletedAt : onboardingCompletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [UserProfile].
extension UserProfilePatterns on UserProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserProfile value)  $default,){
final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserProfile value)?  $default,){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fullName,  String email,  bool emailVerified,  bool phoneVerified,  bool bvnVerified,  bool ninVerified,  bool identityVerified,  String? phone,  String? avatarUrl,  DateTime? onboardingCompletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.fullName,_that.email,_that.emailVerified,_that.phoneVerified,_that.bvnVerified,_that.ninVerified,_that.identityVerified,_that.phone,_that.avatarUrl,_that.onboardingCompletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fullName,  String email,  bool emailVerified,  bool phoneVerified,  bool bvnVerified,  bool ninVerified,  bool identityVerified,  String? phone,  String? avatarUrl,  DateTime? onboardingCompletedAt)  $default,) {final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that.fullName,_that.email,_that.emailVerified,_that.phoneVerified,_that.bvnVerified,_that.ninVerified,_that.identityVerified,_that.phone,_that.avatarUrl,_that.onboardingCompletedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fullName,  String email,  bool emailVerified,  bool phoneVerified,  bool bvnVerified,  bool ninVerified,  bool identityVerified,  String? phone,  String? avatarUrl,  DateTime? onboardingCompletedAt)?  $default,) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.fullName,_that.email,_that.emailVerified,_that.phoneVerified,_that.bvnVerified,_that.ninVerified,_that.identityVerified,_that.phone,_that.avatarUrl,_that.onboardingCompletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserProfile extends UserProfile {
  const _UserProfile({required this.fullName, required this.email, required this.emailVerified, required this.phoneVerified, this.bvnVerified = false, this.ninVerified = false, this.identityVerified = false, this.phone, this.avatarUrl, this.onboardingCompletedAt}): super._();
  factory _UserProfile.fromJson(Map<String, dynamic> json) => _$UserProfileFromJson(json);

@override final  String fullName;
@override final  String email;
@override final  bool emailVerified;
@override final  bool phoneVerified;
@override@JsonKey() final  bool bvnVerified;
@override@JsonKey() final  bool ninVerified;
@override@JsonKey() final  bool identityVerified;
@override final  String? phone;
@override final  String? avatarUrl;
@override final  DateTime? onboardingCompletedAt;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserProfileCopyWith<_UserProfile> get copyWith => __$UserProfileCopyWithImpl<_UserProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserProfile&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.email, email) || other.email == email)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.phoneVerified, phoneVerified) || other.phoneVerified == phoneVerified)&&(identical(other.bvnVerified, bvnVerified) || other.bvnVerified == bvnVerified)&&(identical(other.ninVerified, ninVerified) || other.ninVerified == ninVerified)&&(identical(other.identityVerified, identityVerified) || other.identityVerified == identityVerified)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.onboardingCompletedAt, onboardingCompletedAt) || other.onboardingCompletedAt == onboardingCompletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullName,email,emailVerified,phoneVerified,bvnVerified,ninVerified,identityVerified,phone,avatarUrl,onboardingCompletedAt);

@override
String toString() {
  return 'UserProfile(fullName: $fullName, email: $email, emailVerified: $emailVerified, phoneVerified: $phoneVerified, bvnVerified: $bvnVerified, ninVerified: $ninVerified, identityVerified: $identityVerified, phone: $phone, avatarUrl: $avatarUrl, onboardingCompletedAt: $onboardingCompletedAt)';
}


}

/// @nodoc
abstract mixin class _$UserProfileCopyWith<$Res> implements $UserProfileCopyWith<$Res> {
  factory _$UserProfileCopyWith(_UserProfile value, $Res Function(_UserProfile) _then) = __$UserProfileCopyWithImpl;
@override @useResult
$Res call({
 String fullName, String email, bool emailVerified, bool phoneVerified, bool bvnVerified, bool ninVerified, bool identityVerified, String? phone, String? avatarUrl, DateTime? onboardingCompletedAt
});




}
/// @nodoc
class __$UserProfileCopyWithImpl<$Res>
    implements _$UserProfileCopyWith<$Res> {
  __$UserProfileCopyWithImpl(this._self, this._then);

  final _UserProfile _self;
  final $Res Function(_UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fullName = null,Object? email = null,Object? emailVerified = null,Object? phoneVerified = null,Object? bvnVerified = null,Object? ninVerified = null,Object? identityVerified = null,Object? phone = freezed,Object? avatarUrl = freezed,Object? onboardingCompletedAt = freezed,}) {
  return _then(_UserProfile(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,phoneVerified: null == phoneVerified ? _self.phoneVerified : phoneVerified // ignore: cast_nullable_to_non_nullable
as bool,bvnVerified: null == bvnVerified ? _self.bvnVerified : bvnVerified // ignore: cast_nullable_to_non_nullable
as bool,ninVerified: null == ninVerified ? _self.ninVerified : ninVerified // ignore: cast_nullable_to_non_nullable
as bool,identityVerified: null == identityVerified ? _self.identityVerified : identityVerified // ignore: cast_nullable_to_non_nullable
as bool,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,onboardingCompletedAt: freezed == onboardingCompletedAt ? _self.onboardingCompletedAt : onboardingCompletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$CardSpend {

 String get spent; String get limit; String? get monthlyBudget; String? get monthlySpent; DateTime? get periodStart; DateTime? get resetAt;
/// Create a copy of CardSpend
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardSpendCopyWith<CardSpend> get copyWith => _$CardSpendCopyWithImpl<CardSpend>(this as CardSpend, _$identity);

  /// Serializes this CardSpend to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardSpend&&(identical(other.spent, spent) || other.spent == spent)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.monthlyBudget, monthlyBudget) || other.monthlyBudget == monthlyBudget)&&(identical(other.monthlySpent, monthlySpent) || other.monthlySpent == monthlySpent)&&(identical(other.periodStart, periodStart) || other.periodStart == periodStart)&&(identical(other.resetAt, resetAt) || other.resetAt == resetAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,spent,limit,monthlyBudget,monthlySpent,periodStart,resetAt);

@override
String toString() {
  return 'CardSpend(spent: $spent, limit: $limit, monthlyBudget: $monthlyBudget, monthlySpent: $monthlySpent, periodStart: $periodStart, resetAt: $resetAt)';
}


}

/// @nodoc
abstract mixin class $CardSpendCopyWith<$Res>  {
  factory $CardSpendCopyWith(CardSpend value, $Res Function(CardSpend) _then) = _$CardSpendCopyWithImpl;
@useResult
$Res call({
 String spent, String limit, String? monthlyBudget, String? monthlySpent, DateTime? periodStart, DateTime? resetAt
});




}
/// @nodoc
class _$CardSpendCopyWithImpl<$Res>
    implements $CardSpendCopyWith<$Res> {
  _$CardSpendCopyWithImpl(this._self, this._then);

  final CardSpend _self;
  final $Res Function(CardSpend) _then;

/// Create a copy of CardSpend
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? spent = null,Object? limit = null,Object? monthlyBudget = freezed,Object? monthlySpent = freezed,Object? periodStart = freezed,Object? resetAt = freezed,}) {
  return _then(_self.copyWith(
spent: null == spent ? _self.spent : spent // ignore: cast_nullable_to_non_nullable
as String,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as String,monthlyBudget: freezed == monthlyBudget ? _self.monthlyBudget : monthlyBudget // ignore: cast_nullable_to_non_nullable
as String?,monthlySpent: freezed == monthlySpent ? _self.monthlySpent : monthlySpent // ignore: cast_nullable_to_non_nullable
as String?,periodStart: freezed == periodStart ? _self.periodStart : periodStart // ignore: cast_nullable_to_non_nullable
as DateTime?,resetAt: freezed == resetAt ? _self.resetAt : resetAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CardSpend].
extension CardSpendPatterns on CardSpend {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardSpend value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardSpend() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardSpend value)  $default,){
final _that = this;
switch (_that) {
case _CardSpend():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardSpend value)?  $default,){
final _that = this;
switch (_that) {
case _CardSpend() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String spent,  String limit,  String? monthlyBudget,  String? monthlySpent,  DateTime? periodStart,  DateTime? resetAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardSpend() when $default != null:
return $default(_that.spent,_that.limit,_that.monthlyBudget,_that.monthlySpent,_that.periodStart,_that.resetAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String spent,  String limit,  String? monthlyBudget,  String? monthlySpent,  DateTime? periodStart,  DateTime? resetAt)  $default,) {final _that = this;
switch (_that) {
case _CardSpend():
return $default(_that.spent,_that.limit,_that.monthlyBudget,_that.monthlySpent,_that.periodStart,_that.resetAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String spent,  String limit,  String? monthlyBudget,  String? monthlySpent,  DateTime? periodStart,  DateTime? resetAt)?  $default,) {final _that = this;
switch (_that) {
case _CardSpend() when $default != null:
return $default(_that.spent,_that.limit,_that.monthlyBudget,_that.monthlySpent,_that.periodStart,_that.resetAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardSpend extends CardSpend {
  const _CardSpend({required this.spent, required this.limit, this.monthlyBudget, this.monthlySpent, this.periodStart, this.resetAt}): super._();
  factory _CardSpend.fromJson(Map<String, dynamic> json) => _$CardSpendFromJson(json);

@override final  String spent;
@override final  String limit;
@override final  String? monthlyBudget;
@override final  String? monthlySpent;
@override final  DateTime? periodStart;
@override final  DateTime? resetAt;

/// Create a copy of CardSpend
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardSpendCopyWith<_CardSpend> get copyWith => __$CardSpendCopyWithImpl<_CardSpend>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardSpendToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardSpend&&(identical(other.spent, spent) || other.spent == spent)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.monthlyBudget, monthlyBudget) || other.monthlyBudget == monthlyBudget)&&(identical(other.monthlySpent, monthlySpent) || other.monthlySpent == monthlySpent)&&(identical(other.periodStart, periodStart) || other.periodStart == periodStart)&&(identical(other.resetAt, resetAt) || other.resetAt == resetAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,spent,limit,monthlyBudget,monthlySpent,periodStart,resetAt);

@override
String toString() {
  return 'CardSpend(spent: $spent, limit: $limit, monthlyBudget: $monthlyBudget, monthlySpent: $monthlySpent, periodStart: $periodStart, resetAt: $resetAt)';
}


}

/// @nodoc
abstract mixin class _$CardSpendCopyWith<$Res> implements $CardSpendCopyWith<$Res> {
  factory _$CardSpendCopyWith(_CardSpend value, $Res Function(_CardSpend) _then) = __$CardSpendCopyWithImpl;
@override @useResult
$Res call({
 String spent, String limit, String? monthlyBudget, String? monthlySpent, DateTime? periodStart, DateTime? resetAt
});




}
/// @nodoc
class __$CardSpendCopyWithImpl<$Res>
    implements _$CardSpendCopyWith<$Res> {
  __$CardSpendCopyWithImpl(this._self, this._then);

  final _CardSpend _self;
  final $Res Function(_CardSpend) _then;

/// Create a copy of CardSpend
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? spent = null,Object? limit = null,Object? monthlyBudget = freezed,Object? monthlySpent = freezed,Object? periodStart = freezed,Object? resetAt = freezed,}) {
  return _then(_CardSpend(
spent: null == spent ? _self.spent : spent // ignore: cast_nullable_to_non_nullable
as String,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as String,monthlyBudget: freezed == monthlyBudget ? _self.monthlyBudget : monthlyBudget // ignore: cast_nullable_to_non_nullable
as String?,monthlySpent: freezed == monthlySpent ? _self.monthlySpent : monthlySpent // ignore: cast_nullable_to_non_nullable
as String?,periodStart: freezed == periodStart ? _self.periodStart : periodStart // ignore: cast_nullable_to_non_nullable
as DateTime?,resetAt: freezed == resetAt ? _self.resetAt : resetAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
