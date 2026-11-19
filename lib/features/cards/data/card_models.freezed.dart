// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CardDto {

 String get id; String get cardNumberLast4; String get cardType; String? get brand; CardStatus get status; int get rulesVersion; CardLockType? get creationLockType; DateTime? get retiredAt; String? get retirementReason; String? get retirementStatus; String? get effectiveStatus; DateTime? get controlExpiresAt; bool get merchantSetupRequired; String get monthlySpent; String? get nickname;/// Single-transaction cap, a fixed 2-decimal string.
 String? get maxSpendLimit;/// Per-month cap, a fixed 2-decimal string.
 String? get monthlyLimit;/// Budget preferences carried on the card (top-up + notification toggles).
 bool get allowTopUp; bool get notifyHalfSpent; bool get notifyLowBalance; bool get notifyBudgetReached; String get totalSpent; String get balance; String get currency; String? get expirationType; DateTime? get expirationDate;/// External issuer identity, set only for provider-issued cards.
 String? get externalReferenceId; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of CardDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardDtoCopyWith<CardDto> get copyWith => _$CardDtoCopyWithImpl<CardDto>(this as CardDto, _$identity);

  /// Serializes this CardDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardNumberLast4, cardNumberLast4) || other.cardNumberLast4 == cardNumberLast4)&&(identical(other.cardType, cardType) || other.cardType == cardType)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.status, status) || other.status == status)&&(identical(other.rulesVersion, rulesVersion) || other.rulesVersion == rulesVersion)&&(identical(other.creationLockType, creationLockType) || other.creationLockType == creationLockType)&&(identical(other.retiredAt, retiredAt) || other.retiredAt == retiredAt)&&(identical(other.retirementReason, retirementReason) || other.retirementReason == retirementReason)&&(identical(other.retirementStatus, retirementStatus) || other.retirementStatus == retirementStatus)&&(identical(other.effectiveStatus, effectiveStatus) || other.effectiveStatus == effectiveStatus)&&(identical(other.controlExpiresAt, controlExpiresAt) || other.controlExpiresAt == controlExpiresAt)&&(identical(other.merchantSetupRequired, merchantSetupRequired) || other.merchantSetupRequired == merchantSetupRequired)&&(identical(other.monthlySpent, monthlySpent) || other.monthlySpent == monthlySpent)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.maxSpendLimit, maxSpendLimit) || other.maxSpendLimit == maxSpendLimit)&&(identical(other.monthlyLimit, monthlyLimit) || other.monthlyLimit == monthlyLimit)&&(identical(other.allowTopUp, allowTopUp) || other.allowTopUp == allowTopUp)&&(identical(other.notifyHalfSpent, notifyHalfSpent) || other.notifyHalfSpent == notifyHalfSpent)&&(identical(other.notifyLowBalance, notifyLowBalance) || other.notifyLowBalance == notifyLowBalance)&&(identical(other.notifyBudgetReached, notifyBudgetReached) || other.notifyBudgetReached == notifyBudgetReached)&&(identical(other.totalSpent, totalSpent) || other.totalSpent == totalSpent)&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.expirationType, expirationType) || other.expirationType == expirationType)&&(identical(other.expirationDate, expirationDate) || other.expirationDate == expirationDate)&&(identical(other.externalReferenceId, externalReferenceId) || other.externalReferenceId == externalReferenceId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,cardNumberLast4,cardType,brand,status,rulesVersion,creationLockType,retiredAt,retirementReason,retirementStatus,effectiveStatus,controlExpiresAt,merchantSetupRequired,monthlySpent,nickname,maxSpendLimit,monthlyLimit,allowTopUp,notifyHalfSpent,notifyLowBalance,notifyBudgetReached,totalSpent,balance,currency,expirationType,expirationDate,externalReferenceId,createdAt,updatedAt]);

@override
String toString() {
  return 'CardDto(id: $id, cardNumberLast4: $cardNumberLast4, cardType: $cardType, brand: $brand, status: $status, rulesVersion: $rulesVersion, creationLockType: $creationLockType, retiredAt: $retiredAt, retirementReason: $retirementReason, retirementStatus: $retirementStatus, effectiveStatus: $effectiveStatus, controlExpiresAt: $controlExpiresAt, merchantSetupRequired: $merchantSetupRequired, monthlySpent: $monthlySpent, nickname: $nickname, maxSpendLimit: $maxSpendLimit, monthlyLimit: $monthlyLimit, allowTopUp: $allowTopUp, notifyHalfSpent: $notifyHalfSpent, notifyLowBalance: $notifyLowBalance, notifyBudgetReached: $notifyBudgetReached, totalSpent: $totalSpent, balance: $balance, currency: $currency, expirationType: $expirationType, expirationDate: $expirationDate, externalReferenceId: $externalReferenceId, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $CardDtoCopyWith<$Res>  {
  factory $CardDtoCopyWith(CardDto value, $Res Function(CardDto) _then) = _$CardDtoCopyWithImpl;
@useResult
$Res call({
 String id, String cardNumberLast4, String cardType, String? brand, CardStatus status, int rulesVersion, CardLockType? creationLockType, DateTime? retiredAt, String? retirementReason, String? retirementStatus, String? effectiveStatus, DateTime? controlExpiresAt, bool merchantSetupRequired, String monthlySpent, String? nickname, String? maxSpendLimit, String? monthlyLimit, bool allowTopUp, bool notifyHalfSpent, bool notifyLowBalance, bool notifyBudgetReached, String totalSpent, String balance, String currency, String? expirationType, DateTime? expirationDate, String? externalReferenceId, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$CardDtoCopyWithImpl<$Res>
    implements $CardDtoCopyWith<$Res> {
  _$CardDtoCopyWithImpl(this._self, this._then);

  final CardDto _self;
  final $Res Function(CardDto) _then;

/// Create a copy of CardDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? cardNumberLast4 = null,Object? cardType = null,Object? brand = freezed,Object? status = null,Object? rulesVersion = null,Object? creationLockType = freezed,Object? retiredAt = freezed,Object? retirementReason = freezed,Object? retirementStatus = freezed,Object? effectiveStatus = freezed,Object? controlExpiresAt = freezed,Object? merchantSetupRequired = null,Object? monthlySpent = null,Object? nickname = freezed,Object? maxSpendLimit = freezed,Object? monthlyLimit = freezed,Object? allowTopUp = null,Object? notifyHalfSpent = null,Object? notifyLowBalance = null,Object? notifyBudgetReached = null,Object? totalSpent = null,Object? balance = null,Object? currency = null,Object? expirationType = freezed,Object? expirationDate = freezed,Object? externalReferenceId = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardNumberLast4: null == cardNumberLast4 ? _self.cardNumberLast4 : cardNumberLast4 // ignore: cast_nullable_to_non_nullable
as String,cardType: null == cardType ? _self.cardType : cardType // ignore: cast_nullable_to_non_nullable
as String,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardStatus,rulesVersion: null == rulesVersion ? _self.rulesVersion : rulesVersion // ignore: cast_nullable_to_non_nullable
as int,creationLockType: freezed == creationLockType ? _self.creationLockType : creationLockType // ignore: cast_nullable_to_non_nullable
as CardLockType?,retiredAt: freezed == retiredAt ? _self.retiredAt : retiredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,retirementReason: freezed == retirementReason ? _self.retirementReason : retirementReason // ignore: cast_nullable_to_non_nullable
as String?,retirementStatus: freezed == retirementStatus ? _self.retirementStatus : retirementStatus // ignore: cast_nullable_to_non_nullable
as String?,effectiveStatus: freezed == effectiveStatus ? _self.effectiveStatus : effectiveStatus // ignore: cast_nullable_to_non_nullable
as String?,controlExpiresAt: freezed == controlExpiresAt ? _self.controlExpiresAt : controlExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,merchantSetupRequired: null == merchantSetupRequired ? _self.merchantSetupRequired : merchantSetupRequired // ignore: cast_nullable_to_non_nullable
as bool,monthlySpent: null == monthlySpent ? _self.monthlySpent : monthlySpent // ignore: cast_nullable_to_non_nullable
as String,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,maxSpendLimit: freezed == maxSpendLimit ? _self.maxSpendLimit : maxSpendLimit // ignore: cast_nullable_to_non_nullable
as String?,monthlyLimit: freezed == monthlyLimit ? _self.monthlyLimit : monthlyLimit // ignore: cast_nullable_to_non_nullable
as String?,allowTopUp: null == allowTopUp ? _self.allowTopUp : allowTopUp // ignore: cast_nullable_to_non_nullable
as bool,notifyHalfSpent: null == notifyHalfSpent ? _self.notifyHalfSpent : notifyHalfSpent // ignore: cast_nullable_to_non_nullable
as bool,notifyLowBalance: null == notifyLowBalance ? _self.notifyLowBalance : notifyLowBalance // ignore: cast_nullable_to_non_nullable
as bool,notifyBudgetReached: null == notifyBudgetReached ? _self.notifyBudgetReached : notifyBudgetReached // ignore: cast_nullable_to_non_nullable
as bool,totalSpent: null == totalSpent ? _self.totalSpent : totalSpent // ignore: cast_nullable_to_non_nullable
as String,balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,expirationType: freezed == expirationType ? _self.expirationType : expirationType // ignore: cast_nullable_to_non_nullable
as String?,expirationDate: freezed == expirationDate ? _self.expirationDate : expirationDate // ignore: cast_nullable_to_non_nullable
as DateTime?,externalReferenceId: freezed == externalReferenceId ? _self.externalReferenceId : externalReferenceId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CardDto].
extension CardDtoPatterns on CardDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardDto value)  $default,){
final _that = this;
switch (_that) {
case _CardDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardDto value)?  $default,){
final _that = this;
switch (_that) {
case _CardDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String cardNumberLast4,  String cardType,  String? brand,  CardStatus status,  int rulesVersion,  CardLockType? creationLockType,  DateTime? retiredAt,  String? retirementReason,  String? retirementStatus,  String? effectiveStatus,  DateTime? controlExpiresAt,  bool merchantSetupRequired,  String monthlySpent,  String? nickname,  String? maxSpendLimit,  String? monthlyLimit,  bool allowTopUp,  bool notifyHalfSpent,  bool notifyLowBalance,  bool notifyBudgetReached,  String totalSpent,  String balance,  String currency,  String? expirationType,  DateTime? expirationDate,  String? externalReferenceId,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardDto() when $default != null:
return $default(_that.id,_that.cardNumberLast4,_that.cardType,_that.brand,_that.status,_that.rulesVersion,_that.creationLockType,_that.retiredAt,_that.retirementReason,_that.retirementStatus,_that.effectiveStatus,_that.controlExpiresAt,_that.merchantSetupRequired,_that.monthlySpent,_that.nickname,_that.maxSpendLimit,_that.monthlyLimit,_that.allowTopUp,_that.notifyHalfSpent,_that.notifyLowBalance,_that.notifyBudgetReached,_that.totalSpent,_that.balance,_that.currency,_that.expirationType,_that.expirationDate,_that.externalReferenceId,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String cardNumberLast4,  String cardType,  String? brand,  CardStatus status,  int rulesVersion,  CardLockType? creationLockType,  DateTime? retiredAt,  String? retirementReason,  String? retirementStatus,  String? effectiveStatus,  DateTime? controlExpiresAt,  bool merchantSetupRequired,  String monthlySpent,  String? nickname,  String? maxSpendLimit,  String? monthlyLimit,  bool allowTopUp,  bool notifyHalfSpent,  bool notifyLowBalance,  bool notifyBudgetReached,  String totalSpent,  String balance,  String currency,  String? expirationType,  DateTime? expirationDate,  String? externalReferenceId,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _CardDto():
return $default(_that.id,_that.cardNumberLast4,_that.cardType,_that.brand,_that.status,_that.rulesVersion,_that.creationLockType,_that.retiredAt,_that.retirementReason,_that.retirementStatus,_that.effectiveStatus,_that.controlExpiresAt,_that.merchantSetupRequired,_that.monthlySpent,_that.nickname,_that.maxSpendLimit,_that.monthlyLimit,_that.allowTopUp,_that.notifyHalfSpent,_that.notifyLowBalance,_that.notifyBudgetReached,_that.totalSpent,_that.balance,_that.currency,_that.expirationType,_that.expirationDate,_that.externalReferenceId,_that.createdAt,_that.updatedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String cardNumberLast4,  String cardType,  String? brand,  CardStatus status,  int rulesVersion,  CardLockType? creationLockType,  DateTime? retiredAt,  String? retirementReason,  String? retirementStatus,  String? effectiveStatus,  DateTime? controlExpiresAt,  bool merchantSetupRequired,  String monthlySpent,  String? nickname,  String? maxSpendLimit,  String? monthlyLimit,  bool allowTopUp,  bool notifyHalfSpent,  bool notifyLowBalance,  bool notifyBudgetReached,  String totalSpent,  String balance,  String currency,  String? expirationType,  DateTime? expirationDate,  String? externalReferenceId,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _CardDto() when $default != null:
return $default(_that.id,_that.cardNumberLast4,_that.cardType,_that.brand,_that.status,_that.rulesVersion,_that.creationLockType,_that.retiredAt,_that.retirementReason,_that.retirementStatus,_that.effectiveStatus,_that.controlExpiresAt,_that.merchantSetupRequired,_that.monthlySpent,_that.nickname,_that.maxSpendLimit,_that.monthlyLimit,_that.allowTopUp,_that.notifyHalfSpent,_that.notifyLowBalance,_that.notifyBudgetReached,_that.totalSpent,_that.balance,_that.currency,_that.expirationType,_that.expirationDate,_that.externalReferenceId,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardDto extends CardDto {
  const _CardDto({required this.id, required this.cardNumberLast4, required this.cardType, this.brand, required this.status, this.rulesVersion = 1, this.creationLockType, this.retiredAt, this.retirementReason, this.retirementStatus, this.effectiveStatus, this.controlExpiresAt, this.merchantSetupRequired = false, this.monthlySpent = '0.00', this.nickname, this.maxSpendLimit, this.monthlyLimit, this.allowTopUp = true, this.notifyHalfSpent = true, this.notifyLowBalance = true, this.notifyBudgetReached = true, required this.totalSpent, required this.balance, this.currency = 'NGN', this.expirationType, this.expirationDate, this.externalReferenceId, required this.createdAt, required this.updatedAt}): super._();
  factory _CardDto.fromJson(Map<String, dynamic> json) => _$CardDtoFromJson(json);

@override final  String id;
@override final  String cardNumberLast4;
@override final  String cardType;
@override final  String? brand;
@override final  CardStatus status;
@override@JsonKey() final  int rulesVersion;
@override final  CardLockType? creationLockType;
@override final  DateTime? retiredAt;
@override final  String? retirementReason;
@override final  String? retirementStatus;
@override final  String? effectiveStatus;
@override final  DateTime? controlExpiresAt;
@override@JsonKey() final  bool merchantSetupRequired;
@override@JsonKey() final  String monthlySpent;
@override final  String? nickname;
/// Single-transaction cap, a fixed 2-decimal string.
@override final  String? maxSpendLimit;
/// Per-month cap, a fixed 2-decimal string.
@override final  String? monthlyLimit;
/// Budget preferences carried on the card (top-up + notification toggles).
@override@JsonKey() final  bool allowTopUp;
@override@JsonKey() final  bool notifyHalfSpent;
@override@JsonKey() final  bool notifyLowBalance;
@override@JsonKey() final  bool notifyBudgetReached;
@override final  String totalSpent;
@override final  String balance;
@override@JsonKey() final  String currency;
@override final  String? expirationType;
@override final  DateTime? expirationDate;
/// External issuer identity, set only for provider-issued cards.
@override final  String? externalReferenceId;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of CardDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardDtoCopyWith<_CardDto> get copyWith => __$CardDtoCopyWithImpl<_CardDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardNumberLast4, cardNumberLast4) || other.cardNumberLast4 == cardNumberLast4)&&(identical(other.cardType, cardType) || other.cardType == cardType)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.status, status) || other.status == status)&&(identical(other.rulesVersion, rulesVersion) || other.rulesVersion == rulesVersion)&&(identical(other.creationLockType, creationLockType) || other.creationLockType == creationLockType)&&(identical(other.retiredAt, retiredAt) || other.retiredAt == retiredAt)&&(identical(other.retirementReason, retirementReason) || other.retirementReason == retirementReason)&&(identical(other.retirementStatus, retirementStatus) || other.retirementStatus == retirementStatus)&&(identical(other.effectiveStatus, effectiveStatus) || other.effectiveStatus == effectiveStatus)&&(identical(other.controlExpiresAt, controlExpiresAt) || other.controlExpiresAt == controlExpiresAt)&&(identical(other.merchantSetupRequired, merchantSetupRequired) || other.merchantSetupRequired == merchantSetupRequired)&&(identical(other.monthlySpent, monthlySpent) || other.monthlySpent == monthlySpent)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.maxSpendLimit, maxSpendLimit) || other.maxSpendLimit == maxSpendLimit)&&(identical(other.monthlyLimit, monthlyLimit) || other.monthlyLimit == monthlyLimit)&&(identical(other.allowTopUp, allowTopUp) || other.allowTopUp == allowTopUp)&&(identical(other.notifyHalfSpent, notifyHalfSpent) || other.notifyHalfSpent == notifyHalfSpent)&&(identical(other.notifyLowBalance, notifyLowBalance) || other.notifyLowBalance == notifyLowBalance)&&(identical(other.notifyBudgetReached, notifyBudgetReached) || other.notifyBudgetReached == notifyBudgetReached)&&(identical(other.totalSpent, totalSpent) || other.totalSpent == totalSpent)&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.expirationType, expirationType) || other.expirationType == expirationType)&&(identical(other.expirationDate, expirationDate) || other.expirationDate == expirationDate)&&(identical(other.externalReferenceId, externalReferenceId) || other.externalReferenceId == externalReferenceId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,cardNumberLast4,cardType,brand,status,rulesVersion,creationLockType,retiredAt,retirementReason,retirementStatus,effectiveStatus,controlExpiresAt,merchantSetupRequired,monthlySpent,nickname,maxSpendLimit,monthlyLimit,allowTopUp,notifyHalfSpent,notifyLowBalance,notifyBudgetReached,totalSpent,balance,currency,expirationType,expirationDate,externalReferenceId,createdAt,updatedAt]);

@override
String toString() {
  return 'CardDto(id: $id, cardNumberLast4: $cardNumberLast4, cardType: $cardType, brand: $brand, status: $status, rulesVersion: $rulesVersion, creationLockType: $creationLockType, retiredAt: $retiredAt, retirementReason: $retirementReason, retirementStatus: $retirementStatus, effectiveStatus: $effectiveStatus, controlExpiresAt: $controlExpiresAt, merchantSetupRequired: $merchantSetupRequired, monthlySpent: $monthlySpent, nickname: $nickname, maxSpendLimit: $maxSpendLimit, monthlyLimit: $monthlyLimit, allowTopUp: $allowTopUp, notifyHalfSpent: $notifyHalfSpent, notifyLowBalance: $notifyLowBalance, notifyBudgetReached: $notifyBudgetReached, totalSpent: $totalSpent, balance: $balance, currency: $currency, expirationType: $expirationType, expirationDate: $expirationDate, externalReferenceId: $externalReferenceId, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CardDtoCopyWith<$Res> implements $CardDtoCopyWith<$Res> {
  factory _$CardDtoCopyWith(_CardDto value, $Res Function(_CardDto) _then) = __$CardDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String cardNumberLast4, String cardType, String? brand, CardStatus status, int rulesVersion, CardLockType? creationLockType, DateTime? retiredAt, String? retirementReason, String? retirementStatus, String? effectiveStatus, DateTime? controlExpiresAt, bool merchantSetupRequired, String monthlySpent, String? nickname, String? maxSpendLimit, String? monthlyLimit, bool allowTopUp, bool notifyHalfSpent, bool notifyLowBalance, bool notifyBudgetReached, String totalSpent, String balance, String currency, String? expirationType, DateTime? expirationDate, String? externalReferenceId, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$CardDtoCopyWithImpl<$Res>
    implements _$CardDtoCopyWith<$Res> {
  __$CardDtoCopyWithImpl(this._self, this._then);

  final _CardDto _self;
  final $Res Function(_CardDto) _then;

/// Create a copy of CardDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? cardNumberLast4 = null,Object? cardType = null,Object? brand = freezed,Object? status = null,Object? rulesVersion = null,Object? creationLockType = freezed,Object? retiredAt = freezed,Object? retirementReason = freezed,Object? retirementStatus = freezed,Object? effectiveStatus = freezed,Object? controlExpiresAt = freezed,Object? merchantSetupRequired = null,Object? monthlySpent = null,Object? nickname = freezed,Object? maxSpendLimit = freezed,Object? monthlyLimit = freezed,Object? allowTopUp = null,Object? notifyHalfSpent = null,Object? notifyLowBalance = null,Object? notifyBudgetReached = null,Object? totalSpent = null,Object? balance = null,Object? currency = null,Object? expirationType = freezed,Object? expirationDate = freezed,Object? externalReferenceId = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_CardDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardNumberLast4: null == cardNumberLast4 ? _self.cardNumberLast4 : cardNumberLast4 // ignore: cast_nullable_to_non_nullable
as String,cardType: null == cardType ? _self.cardType : cardType // ignore: cast_nullable_to_non_nullable
as String,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardStatus,rulesVersion: null == rulesVersion ? _self.rulesVersion : rulesVersion // ignore: cast_nullable_to_non_nullable
as int,creationLockType: freezed == creationLockType ? _self.creationLockType : creationLockType // ignore: cast_nullable_to_non_nullable
as CardLockType?,retiredAt: freezed == retiredAt ? _self.retiredAt : retiredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,retirementReason: freezed == retirementReason ? _self.retirementReason : retirementReason // ignore: cast_nullable_to_non_nullable
as String?,retirementStatus: freezed == retirementStatus ? _self.retirementStatus : retirementStatus // ignore: cast_nullable_to_non_nullable
as String?,effectiveStatus: freezed == effectiveStatus ? _self.effectiveStatus : effectiveStatus // ignore: cast_nullable_to_non_nullable
as String?,controlExpiresAt: freezed == controlExpiresAt ? _self.controlExpiresAt : controlExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,merchantSetupRequired: null == merchantSetupRequired ? _self.merchantSetupRequired : merchantSetupRequired // ignore: cast_nullable_to_non_nullable
as bool,monthlySpent: null == monthlySpent ? _self.monthlySpent : monthlySpent // ignore: cast_nullable_to_non_nullable
as String,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,maxSpendLimit: freezed == maxSpendLimit ? _self.maxSpendLimit : maxSpendLimit // ignore: cast_nullable_to_non_nullable
as String?,monthlyLimit: freezed == monthlyLimit ? _self.monthlyLimit : monthlyLimit // ignore: cast_nullable_to_non_nullable
as String?,allowTopUp: null == allowTopUp ? _self.allowTopUp : allowTopUp // ignore: cast_nullable_to_non_nullable
as bool,notifyHalfSpent: null == notifyHalfSpent ? _self.notifyHalfSpent : notifyHalfSpent // ignore: cast_nullable_to_non_nullable
as bool,notifyLowBalance: null == notifyLowBalance ? _self.notifyLowBalance : notifyLowBalance // ignore: cast_nullable_to_non_nullable
as bool,notifyBudgetReached: null == notifyBudgetReached ? _self.notifyBudgetReached : notifyBudgetReached // ignore: cast_nullable_to_non_nullable
as bool,totalSpent: null == totalSpent ? _self.totalSpent : totalSpent // ignore: cast_nullable_to_non_nullable
as String,balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,expirationType: freezed == expirationType ? _self.expirationType : expirationType // ignore: cast_nullable_to_non_nullable
as String?,expirationDate: freezed == expirationDate ? _self.expirationDate : expirationDate // ignore: cast_nullable_to_non_nullable
as DateTime?,externalReferenceId: freezed == externalReferenceId ? _self.externalReferenceId : externalReferenceId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$CardLockDto {

 String get id; String get cardId; CardLockType get lockType; Map<String, dynamic> get config; bool get isActive; DateTime get createdAt;
/// Create a copy of CardLockDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardLockDtoCopyWith<CardLockDto> get copyWith => _$CardLockDtoCopyWithImpl<CardLockDto>(this as CardLockDto, _$identity);

  /// Serializes this CardLockDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardLockDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.lockType, lockType) || other.lockType == lockType)&&const DeepCollectionEquality().equals(other.config, config)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,lockType,const DeepCollectionEquality().hash(config),isActive,createdAt);

@override
String toString() {
  return 'CardLockDto(id: $id, cardId: $cardId, lockType: $lockType, config: $config, isActive: $isActive, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $CardLockDtoCopyWith<$Res>  {
  factory $CardLockDtoCopyWith(CardLockDto value, $Res Function(CardLockDto) _then) = _$CardLockDtoCopyWithImpl;
@useResult
$Res call({
 String id, String cardId, CardLockType lockType, Map<String, dynamic> config, bool isActive, DateTime createdAt
});




}
/// @nodoc
class _$CardLockDtoCopyWithImpl<$Res>
    implements $CardLockDtoCopyWith<$Res> {
  _$CardLockDtoCopyWithImpl(this._self, this._then);

  final CardLockDto _self;
  final $Res Function(CardLockDto) _then;

/// Create a copy of CardLockDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? cardId = null,Object? lockType = null,Object? config = null,Object? isActive = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,lockType: null == lockType ? _self.lockType : lockType // ignore: cast_nullable_to_non_nullable
as CardLockType,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CardLockDto].
extension CardLockDtoPatterns on CardLockDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardLockDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardLockDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardLockDto value)  $default,){
final _that = this;
switch (_that) {
case _CardLockDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardLockDto value)?  $default,){
final _that = this;
switch (_that) {
case _CardLockDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String cardId,  CardLockType lockType,  Map<String, dynamic> config,  bool isActive,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardLockDto() when $default != null:
return $default(_that.id,_that.cardId,_that.lockType,_that.config,_that.isActive,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String cardId,  CardLockType lockType,  Map<String, dynamic> config,  bool isActive,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _CardLockDto():
return $default(_that.id,_that.cardId,_that.lockType,_that.config,_that.isActive,_that.createdAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String cardId,  CardLockType lockType,  Map<String, dynamic> config,  bool isActive,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _CardLockDto() when $default != null:
return $default(_that.id,_that.cardId,_that.lockType,_that.config,_that.isActive,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardLockDto extends CardLockDto {
  const _CardLockDto({required this.id, required this.cardId, required this.lockType, final  Map<String, dynamic> config = const <String, dynamic>{}, this.isActive = true, required this.createdAt}): _config = config,super._();
  factory _CardLockDto.fromJson(Map<String, dynamic> json) => _$CardLockDtoFromJson(json);

@override final  String id;
@override final  String cardId;
@override final  CardLockType lockType;
 final  Map<String, dynamic> _config;
@override@JsonKey() Map<String, dynamic> get config {
  if (_config is EqualUnmodifiableMapView) return _config;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_config);
}

@override@JsonKey() final  bool isActive;
@override final  DateTime createdAt;

/// Create a copy of CardLockDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardLockDtoCopyWith<_CardLockDto> get copyWith => __$CardLockDtoCopyWithImpl<_CardLockDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardLockDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardLockDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.lockType, lockType) || other.lockType == lockType)&&const DeepCollectionEquality().equals(other._config, _config)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,lockType,const DeepCollectionEquality().hash(_config),isActive,createdAt);

@override
String toString() {
  return 'CardLockDto(id: $id, cardId: $cardId, lockType: $lockType, config: $config, isActive: $isActive, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$CardLockDtoCopyWith<$Res> implements $CardLockDtoCopyWith<$Res> {
  factory _$CardLockDtoCopyWith(_CardLockDto value, $Res Function(_CardLockDto) _then) = __$CardLockDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String cardId, CardLockType lockType, Map<String, dynamic> config, bool isActive, DateTime createdAt
});




}
/// @nodoc
class __$CardLockDtoCopyWithImpl<$Res>
    implements _$CardLockDtoCopyWith<$Res> {
  __$CardLockDtoCopyWithImpl(this._self, this._then);

  final _CardLockDto _self;
  final $Res Function(_CardLockDto) _then;

/// Create a copy of CardLockDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? cardId = null,Object? lockType = null,Object? config = null,Object? isActive = null,Object? createdAt = null,}) {
  return _then(_CardLockDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,lockType: null == lockType ? _self.lockType : lockType // ignore: cast_nullable_to_non_nullable
as CardLockType,config: null == config ? _self._config : config // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$CardMerchantDto {

 String get id; String get cardId; String get merchantName; String? get merchantCode; DateTime get createdAt;
/// Create a copy of CardMerchantDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardMerchantDtoCopyWith<CardMerchantDto> get copyWith => _$CardMerchantDtoCopyWithImpl<CardMerchantDto>(this as CardMerchantDto, _$identity);

  /// Serializes this CardMerchantDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardMerchantDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.merchantName, merchantName) || other.merchantName == merchantName)&&(identical(other.merchantCode, merchantCode) || other.merchantCode == merchantCode)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,merchantName,merchantCode,createdAt);

@override
String toString() {
  return 'CardMerchantDto(id: $id, cardId: $cardId, merchantName: $merchantName, merchantCode: $merchantCode, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $CardMerchantDtoCopyWith<$Res>  {
  factory $CardMerchantDtoCopyWith(CardMerchantDto value, $Res Function(CardMerchantDto) _then) = _$CardMerchantDtoCopyWithImpl;
@useResult
$Res call({
 String id, String cardId, String merchantName, String? merchantCode, DateTime createdAt
});




}
/// @nodoc
class _$CardMerchantDtoCopyWithImpl<$Res>
    implements $CardMerchantDtoCopyWith<$Res> {
  _$CardMerchantDtoCopyWithImpl(this._self, this._then);

  final CardMerchantDto _self;
  final $Res Function(CardMerchantDto) _then;

/// Create a copy of CardMerchantDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? cardId = null,Object? merchantName = null,Object? merchantCode = freezed,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,merchantName: null == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String,merchantCode: freezed == merchantCode ? _self.merchantCode : merchantCode // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CardMerchantDto].
extension CardMerchantDtoPatterns on CardMerchantDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardMerchantDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardMerchantDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardMerchantDto value)  $default,){
final _that = this;
switch (_that) {
case _CardMerchantDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardMerchantDto value)?  $default,){
final _that = this;
switch (_that) {
case _CardMerchantDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String cardId,  String merchantName,  String? merchantCode,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardMerchantDto() when $default != null:
return $default(_that.id,_that.cardId,_that.merchantName,_that.merchantCode,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String cardId,  String merchantName,  String? merchantCode,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _CardMerchantDto():
return $default(_that.id,_that.cardId,_that.merchantName,_that.merchantCode,_that.createdAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String cardId,  String merchantName,  String? merchantCode,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _CardMerchantDto() when $default != null:
return $default(_that.id,_that.cardId,_that.merchantName,_that.merchantCode,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardMerchantDto extends CardMerchantDto {
  const _CardMerchantDto({required this.id, required this.cardId, required this.merchantName, this.merchantCode, required this.createdAt}): super._();
  factory _CardMerchantDto.fromJson(Map<String, dynamic> json) => _$CardMerchantDtoFromJson(json);

@override final  String id;
@override final  String cardId;
@override final  String merchantName;
@override final  String? merchantCode;
@override final  DateTime createdAt;

/// Create a copy of CardMerchantDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardMerchantDtoCopyWith<_CardMerchantDto> get copyWith => __$CardMerchantDtoCopyWithImpl<_CardMerchantDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardMerchantDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardMerchantDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.merchantName, merchantName) || other.merchantName == merchantName)&&(identical(other.merchantCode, merchantCode) || other.merchantCode == merchantCode)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,merchantName,merchantCode,createdAt);

@override
String toString() {
  return 'CardMerchantDto(id: $id, cardId: $cardId, merchantName: $merchantName, merchantCode: $merchantCode, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$CardMerchantDtoCopyWith<$Res> implements $CardMerchantDtoCopyWith<$Res> {
  factory _$CardMerchantDtoCopyWith(_CardMerchantDto value, $Res Function(_CardMerchantDto) _then) = __$CardMerchantDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String cardId, String merchantName, String? merchantCode, DateTime createdAt
});




}
/// @nodoc
class __$CardMerchantDtoCopyWithImpl<$Res>
    implements _$CardMerchantDtoCopyWith<$Res> {
  __$CardMerchantDtoCopyWithImpl(this._self, this._then);

  final _CardMerchantDto _self;
  final $Res Function(_CardMerchantDto) _then;

/// Create a copy of CardMerchantDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? cardId = null,Object? merchantName = null,Object? merchantCode = freezed,Object? createdAt = null,}) {
  return _then(_CardMerchantDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,merchantName: null == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String,merchantCode: freezed == merchantCode ? _self.merchantCode : merchantCode // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$CardCategoryDto {

 String get id; String get cardId; CardRestrictedCategory get category; bool get isAllowed; DateTime get createdAt;
/// Create a copy of CardCategoryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardCategoryDtoCopyWith<CardCategoryDto> get copyWith => _$CardCategoryDtoCopyWithImpl<CardCategoryDto>(this as CardCategoryDto, _$identity);

  /// Serializes this CardCategoryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardCategoryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.category, category) || other.category == category)&&(identical(other.isAllowed, isAllowed) || other.isAllowed == isAllowed)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,category,isAllowed,createdAt);

@override
String toString() {
  return 'CardCategoryDto(id: $id, cardId: $cardId, category: $category, isAllowed: $isAllowed, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $CardCategoryDtoCopyWith<$Res>  {
  factory $CardCategoryDtoCopyWith(CardCategoryDto value, $Res Function(CardCategoryDto) _then) = _$CardCategoryDtoCopyWithImpl;
@useResult
$Res call({
 String id, String cardId, CardRestrictedCategory category, bool isAllowed, DateTime createdAt
});




}
/// @nodoc
class _$CardCategoryDtoCopyWithImpl<$Res>
    implements $CardCategoryDtoCopyWith<$Res> {
  _$CardCategoryDtoCopyWithImpl(this._self, this._then);

  final CardCategoryDto _self;
  final $Res Function(CardCategoryDto) _then;

/// Create a copy of CardCategoryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? cardId = null,Object? category = null,Object? isAllowed = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as CardRestrictedCategory,isAllowed: null == isAllowed ? _self.isAllowed : isAllowed // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CardCategoryDto].
extension CardCategoryDtoPatterns on CardCategoryDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardCategoryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardCategoryDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardCategoryDto value)  $default,){
final _that = this;
switch (_that) {
case _CardCategoryDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardCategoryDto value)?  $default,){
final _that = this;
switch (_that) {
case _CardCategoryDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String cardId,  CardRestrictedCategory category,  bool isAllowed,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardCategoryDto() when $default != null:
return $default(_that.id,_that.cardId,_that.category,_that.isAllowed,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String cardId,  CardRestrictedCategory category,  bool isAllowed,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _CardCategoryDto():
return $default(_that.id,_that.cardId,_that.category,_that.isAllowed,_that.createdAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String cardId,  CardRestrictedCategory category,  bool isAllowed,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _CardCategoryDto() when $default != null:
return $default(_that.id,_that.cardId,_that.category,_that.isAllowed,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardCategoryDto extends CardCategoryDto {
  const _CardCategoryDto({required this.id, required this.cardId, required this.category, this.isAllowed = false, required this.createdAt}): super._();
  factory _CardCategoryDto.fromJson(Map<String, dynamic> json) => _$CardCategoryDtoFromJson(json);

@override final  String id;
@override final  String cardId;
@override final  CardRestrictedCategory category;
@override@JsonKey() final  bool isAllowed;
@override final  DateTime createdAt;

/// Create a copy of CardCategoryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardCategoryDtoCopyWith<_CardCategoryDto> get copyWith => __$CardCategoryDtoCopyWithImpl<_CardCategoryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardCategoryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardCategoryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.category, category) || other.category == category)&&(identical(other.isAllowed, isAllowed) || other.isAllowed == isAllowed)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,category,isAllowed,createdAt);

@override
String toString() {
  return 'CardCategoryDto(id: $id, cardId: $cardId, category: $category, isAllowed: $isAllowed, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$CardCategoryDtoCopyWith<$Res> implements $CardCategoryDtoCopyWith<$Res> {
  factory _$CardCategoryDtoCopyWith(_CardCategoryDto value, $Res Function(_CardCategoryDto) _then) = __$CardCategoryDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String cardId, CardRestrictedCategory category, bool isAllowed, DateTime createdAt
});




}
/// @nodoc
class __$CardCategoryDtoCopyWithImpl<$Res>
    implements _$CardCategoryDtoCopyWith<$Res> {
  __$CardCategoryDtoCopyWithImpl(this._self, this._then);

  final _CardCategoryDto _self;
  final $Res Function(_CardCategoryDto) _then;

/// Create a copy of CardCategoryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? cardId = null,Object? category = null,Object? isAllowed = null,Object? createdAt = null,}) {
  return _then(_CardCategoryDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as CardRestrictedCategory,isAllowed: null == isAllowed ? _self.isAllowed : isAllowed // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$CardHistoryDto {

 String get id; String get cardId; String get event; Map<String, dynamic> get changes; DateTime get createdAt;
/// Create a copy of CardHistoryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardHistoryDtoCopyWith<CardHistoryDto> get copyWith => _$CardHistoryDtoCopyWithImpl<CardHistoryDto>(this as CardHistoryDto, _$identity);

  /// Serializes this CardHistoryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardHistoryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.event, event) || other.event == event)&&const DeepCollectionEquality().equals(other.changes, changes)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,event,const DeepCollectionEquality().hash(changes),createdAt);

@override
String toString() {
  return 'CardHistoryDto(id: $id, cardId: $cardId, event: $event, changes: $changes, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $CardHistoryDtoCopyWith<$Res>  {
  factory $CardHistoryDtoCopyWith(CardHistoryDto value, $Res Function(CardHistoryDto) _then) = _$CardHistoryDtoCopyWithImpl;
@useResult
$Res call({
 String id, String cardId, String event, Map<String, dynamic> changes, DateTime createdAt
});




}
/// @nodoc
class _$CardHistoryDtoCopyWithImpl<$Res>
    implements $CardHistoryDtoCopyWith<$Res> {
  _$CardHistoryDtoCopyWithImpl(this._self, this._then);

  final CardHistoryDto _self;
  final $Res Function(CardHistoryDto) _then;

/// Create a copy of CardHistoryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? cardId = null,Object? event = null,Object? changes = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,event: null == event ? _self.event : event // ignore: cast_nullable_to_non_nullable
as String,changes: null == changes ? _self.changes : changes // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CardHistoryDto].
extension CardHistoryDtoPatterns on CardHistoryDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardHistoryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardHistoryDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardHistoryDto value)  $default,){
final _that = this;
switch (_that) {
case _CardHistoryDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardHistoryDto value)?  $default,){
final _that = this;
switch (_that) {
case _CardHistoryDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String cardId,  String event,  Map<String, dynamic> changes,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardHistoryDto() when $default != null:
return $default(_that.id,_that.cardId,_that.event,_that.changes,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String cardId,  String event,  Map<String, dynamic> changes,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _CardHistoryDto():
return $default(_that.id,_that.cardId,_that.event,_that.changes,_that.createdAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String cardId,  String event,  Map<String, dynamic> changes,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _CardHistoryDto() when $default != null:
return $default(_that.id,_that.cardId,_that.event,_that.changes,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardHistoryDto extends CardHistoryDto {
  const _CardHistoryDto({required this.id, required this.cardId, required this.event, final  Map<String, dynamic> changes = const <String, dynamic>{}, required this.createdAt}): _changes = changes,super._();
  factory _CardHistoryDto.fromJson(Map<String, dynamic> json) => _$CardHistoryDtoFromJson(json);

@override final  String id;
@override final  String cardId;
@override final  String event;
 final  Map<String, dynamic> _changes;
@override@JsonKey() Map<String, dynamic> get changes {
  if (_changes is EqualUnmodifiableMapView) return _changes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_changes);
}

@override final  DateTime createdAt;

/// Create a copy of CardHistoryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardHistoryDtoCopyWith<_CardHistoryDto> get copyWith => __$CardHistoryDtoCopyWithImpl<_CardHistoryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardHistoryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardHistoryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.event, event) || other.event == event)&&const DeepCollectionEquality().equals(other._changes, _changes)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,cardId,event,const DeepCollectionEquality().hash(_changes),createdAt);

@override
String toString() {
  return 'CardHistoryDto(id: $id, cardId: $cardId, event: $event, changes: $changes, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$CardHistoryDtoCopyWith<$Res> implements $CardHistoryDtoCopyWith<$Res> {
  factory _$CardHistoryDtoCopyWith(_CardHistoryDto value, $Res Function(_CardHistoryDto) _then) = __$CardHistoryDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String cardId, String event, Map<String, dynamic> changes, DateTime createdAt
});




}
/// @nodoc
class __$CardHistoryDtoCopyWithImpl<$Res>
    implements _$CardHistoryDtoCopyWith<$Res> {
  __$CardHistoryDtoCopyWithImpl(this._self, this._then);

  final _CardHistoryDto _self;
  final $Res Function(_CardHistoryDto) _then;

/// Create a copy of CardHistoryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? cardId = null,Object? event = null,Object? changes = null,Object? createdAt = null,}) {
  return _then(_CardHistoryDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String,event: null == event ? _self.event : event // ignore: cast_nullable_to_non_nullable
as String,changes: null == changes ? _self._changes : changes // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$CardTransaction {

 String get id; CardTransactionType get type; CardTransactionStatus get status; CardApprovalStatus get approvalStatus;/// Fixed 2-decimal string — format with `MoneyFormatter`, never parse.
 String get amount; String get currency; DateTime get createdAt; String? get description; bool get isIncoming;
/// Create a copy of CardTransaction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardTransactionCopyWith<CardTransaction> get copyWith => _$CardTransactionCopyWithImpl<CardTransaction>(this as CardTransaction, _$identity);

  /// Serializes this CardTransaction to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardTransaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.status, status) || other.status == status)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.description, description) || other.description == description)&&(identical(other.isIncoming, isIncoming) || other.isIncoming == isIncoming));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,type,status,approvalStatus,amount,currency,createdAt,description,isIncoming);

@override
String toString() {
  return 'CardTransaction(id: $id, type: $type, status: $status, approvalStatus: $approvalStatus, amount: $amount, currency: $currency, createdAt: $createdAt, description: $description, isIncoming: $isIncoming)';
}


}

/// @nodoc
abstract mixin class $CardTransactionCopyWith<$Res>  {
  factory $CardTransactionCopyWith(CardTransaction value, $Res Function(CardTransaction) _then) = _$CardTransactionCopyWithImpl;
@useResult
$Res call({
 String id, CardTransactionType type, CardTransactionStatus status, CardApprovalStatus approvalStatus, String amount, String currency, DateTime createdAt, String? description, bool isIncoming
});




}
/// @nodoc
class _$CardTransactionCopyWithImpl<$Res>
    implements $CardTransactionCopyWith<$Res> {
  _$CardTransactionCopyWithImpl(this._self, this._then);

  final CardTransaction _self;
  final $Res Function(CardTransaction) _then;

/// Create a copy of CardTransaction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? status = null,Object? approvalStatus = null,Object? amount = null,Object? currency = null,Object? createdAt = null,Object? description = freezed,Object? isIncoming = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as CardTransactionType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardTransactionStatus,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as CardApprovalStatus,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isIncoming: null == isIncoming ? _self.isIncoming : isIncoming // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CardTransaction].
extension CardTransactionPatterns on CardTransaction {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardTransaction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardTransaction() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardTransaction value)  $default,){
final _that = this;
switch (_that) {
case _CardTransaction():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardTransaction value)?  $default,){
final _that = this;
switch (_that) {
case _CardTransaction() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  CardTransactionType type,  CardTransactionStatus status,  CardApprovalStatus approvalStatus,  String amount,  String currency,  DateTime createdAt,  String? description,  bool isIncoming)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardTransaction() when $default != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  CardTransactionType type,  CardTransactionStatus status,  CardApprovalStatus approvalStatus,  String amount,  String currency,  DateTime createdAt,  String? description,  bool isIncoming)  $default,) {final _that = this;
switch (_that) {
case _CardTransaction():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  CardTransactionType type,  CardTransactionStatus status,  CardApprovalStatus approvalStatus,  String amount,  String currency,  DateTime createdAt,  String? description,  bool isIncoming)?  $default,) {final _that = this;
switch (_that) {
case _CardTransaction() when $default != null:
return $default(_that.id,_that.type,_that.status,_that.approvalStatus,_that.amount,_that.currency,_that.createdAt,_that.description,_that.isIncoming);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CardTransaction extends CardTransaction {
  const _CardTransaction({required this.id, required this.type, required this.status, required this.approvalStatus, required this.amount, required this.currency, required this.createdAt, this.description, this.isIncoming = false}): super._();
  factory _CardTransaction.fromJson(Map<String, dynamic> json) => _$CardTransactionFromJson(json);

@override final  String id;
@override final  CardTransactionType type;
@override final  CardTransactionStatus status;
@override final  CardApprovalStatus approvalStatus;
/// Fixed 2-decimal string — format with `MoneyFormatter`, never parse.
@override final  String amount;
@override final  String currency;
@override final  DateTime createdAt;
@override final  String? description;
@override@JsonKey() final  bool isIncoming;

/// Create a copy of CardTransaction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardTransactionCopyWith<_CardTransaction> get copyWith => __$CardTransactionCopyWithImpl<_CardTransaction>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardTransactionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardTransaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.status, status) || other.status == status)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.description, description) || other.description == description)&&(identical(other.isIncoming, isIncoming) || other.isIncoming == isIncoming));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,type,status,approvalStatus,amount,currency,createdAt,description,isIncoming);

@override
String toString() {
  return 'CardTransaction(id: $id, type: $type, status: $status, approvalStatus: $approvalStatus, amount: $amount, currency: $currency, createdAt: $createdAt, description: $description, isIncoming: $isIncoming)';
}


}

/// @nodoc
abstract mixin class _$CardTransactionCopyWith<$Res> implements $CardTransactionCopyWith<$Res> {
  factory _$CardTransactionCopyWith(_CardTransaction value, $Res Function(_CardTransaction) _then) = __$CardTransactionCopyWithImpl;
@override @useResult
$Res call({
 String id, CardTransactionType type, CardTransactionStatus status, CardApprovalStatus approvalStatus, String amount, String currency, DateTime createdAt, String? description, bool isIncoming
});




}
/// @nodoc
class __$CardTransactionCopyWithImpl<$Res>
    implements _$CardTransactionCopyWith<$Res> {
  __$CardTransactionCopyWithImpl(this._self, this._then);

  final _CardTransaction _self;
  final $Res Function(_CardTransaction) _then;

/// Create a copy of CardTransaction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? status = null,Object? approvalStatus = null,Object? amount = null,Object? currency = null,Object? createdAt = null,Object? description = freezed,Object? isIncoming = null,}) {
  return _then(_CardTransaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as CardTransactionType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardTransactionStatus,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as CardApprovalStatus,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isIncoming: null == isIncoming ? _self.isIncoming : isIncoming // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
