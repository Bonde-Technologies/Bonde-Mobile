// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_card_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreateCardRequest {

 String? get nickname;@JsonKey(includeIfNull: false) String? get brand;@JsonKey(includeIfNull: false) Map<String, dynamic>? get configuration; CardLockType? get ruleType; String? get maxSpendLimit; String? get monthlyLimit; bool? get allowTopUp; bool? get notifyHalfSpent; bool? get notifyLowBalance; bool? get notifyBudgetReached;
/// Create a copy of CreateCardRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateCardRequestCopyWith<CreateCardRequest> get copyWith => _$CreateCardRequestCopyWithImpl<CreateCardRequest>(this as CreateCardRequest, _$identity);

  /// Serializes this CreateCardRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateCardRequest&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.brand, brand) || other.brand == brand)&&const DeepCollectionEquality().equals(other.configuration, configuration)&&(identical(other.ruleType, ruleType) || other.ruleType == ruleType)&&(identical(other.maxSpendLimit, maxSpendLimit) || other.maxSpendLimit == maxSpendLimit)&&(identical(other.monthlyLimit, monthlyLimit) || other.monthlyLimit == monthlyLimit)&&(identical(other.allowTopUp, allowTopUp) || other.allowTopUp == allowTopUp)&&(identical(other.notifyHalfSpent, notifyHalfSpent) || other.notifyHalfSpent == notifyHalfSpent)&&(identical(other.notifyLowBalance, notifyLowBalance) || other.notifyLowBalance == notifyLowBalance)&&(identical(other.notifyBudgetReached, notifyBudgetReached) || other.notifyBudgetReached == notifyBudgetReached));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,nickname,brand,const DeepCollectionEquality().hash(configuration),ruleType,maxSpendLimit,monthlyLimit,allowTopUp,notifyHalfSpent,notifyLowBalance,notifyBudgetReached);

@override
String toString() {
  return 'CreateCardRequest(nickname: $nickname, brand: $brand, configuration: $configuration, ruleType: $ruleType, maxSpendLimit: $maxSpendLimit, monthlyLimit: $monthlyLimit, allowTopUp: $allowTopUp, notifyHalfSpent: $notifyHalfSpent, notifyLowBalance: $notifyLowBalance, notifyBudgetReached: $notifyBudgetReached)';
}


}

/// @nodoc
abstract mixin class $CreateCardRequestCopyWith<$Res>  {
  factory $CreateCardRequestCopyWith(CreateCardRequest value, $Res Function(CreateCardRequest) _then) = _$CreateCardRequestCopyWithImpl;
@useResult
$Res call({
 String? nickname,@JsonKey(includeIfNull: false) String? brand,@JsonKey(includeIfNull: false) Map<String, dynamic>? configuration, CardLockType? ruleType, String? maxSpendLimit, String? monthlyLimit, bool? allowTopUp, bool? notifyHalfSpent, bool? notifyLowBalance, bool? notifyBudgetReached
});




}
/// @nodoc
class _$CreateCardRequestCopyWithImpl<$Res>
    implements $CreateCardRequestCopyWith<$Res> {
  _$CreateCardRequestCopyWithImpl(this._self, this._then);

  final CreateCardRequest _self;
  final $Res Function(CreateCardRequest) _then;

/// Create a copy of CreateCardRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? nickname = freezed,Object? brand = freezed,Object? configuration = freezed,Object? ruleType = freezed,Object? maxSpendLimit = freezed,Object? monthlyLimit = freezed,Object? allowTopUp = freezed,Object? notifyHalfSpent = freezed,Object? notifyLowBalance = freezed,Object? notifyBudgetReached = freezed,}) {
  return _then(_self.copyWith(
nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,configuration: freezed == configuration ? _self.configuration : configuration // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,ruleType: freezed == ruleType ? _self.ruleType : ruleType // ignore: cast_nullable_to_non_nullable
as CardLockType?,maxSpendLimit: freezed == maxSpendLimit ? _self.maxSpendLimit : maxSpendLimit // ignore: cast_nullable_to_non_nullable
as String?,monthlyLimit: freezed == monthlyLimit ? _self.monthlyLimit : monthlyLimit // ignore: cast_nullable_to_non_nullable
as String?,allowTopUp: freezed == allowTopUp ? _self.allowTopUp : allowTopUp // ignore: cast_nullable_to_non_nullable
as bool?,notifyHalfSpent: freezed == notifyHalfSpent ? _self.notifyHalfSpent : notifyHalfSpent // ignore: cast_nullable_to_non_nullable
as bool?,notifyLowBalance: freezed == notifyLowBalance ? _self.notifyLowBalance : notifyLowBalance // ignore: cast_nullable_to_non_nullable
as bool?,notifyBudgetReached: freezed == notifyBudgetReached ? _self.notifyBudgetReached : notifyBudgetReached // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [CreateCardRequest].
extension CreateCardRequestPatterns on CreateCardRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CreateCardRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CreateCardRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CreateCardRequest value)  $default,){
final _that = this;
switch (_that) {
case _CreateCardRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CreateCardRequest value)?  $default,){
final _that = this;
switch (_that) {
case _CreateCardRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? nickname, @JsonKey(includeIfNull: false)  String? brand, @JsonKey(includeIfNull: false)  Map<String, dynamic>? configuration,  CardLockType? ruleType,  String? maxSpendLimit,  String? monthlyLimit,  bool? allowTopUp,  bool? notifyHalfSpent,  bool? notifyLowBalance,  bool? notifyBudgetReached)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CreateCardRequest() when $default != null:
return $default(_that.nickname,_that.brand,_that.configuration,_that.ruleType,_that.maxSpendLimit,_that.monthlyLimit,_that.allowTopUp,_that.notifyHalfSpent,_that.notifyLowBalance,_that.notifyBudgetReached);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? nickname, @JsonKey(includeIfNull: false)  String? brand, @JsonKey(includeIfNull: false)  Map<String, dynamic>? configuration,  CardLockType? ruleType,  String? maxSpendLimit,  String? monthlyLimit,  bool? allowTopUp,  bool? notifyHalfSpent,  bool? notifyLowBalance,  bool? notifyBudgetReached)  $default,) {final _that = this;
switch (_that) {
case _CreateCardRequest():
return $default(_that.nickname,_that.brand,_that.configuration,_that.ruleType,_that.maxSpendLimit,_that.monthlyLimit,_that.allowTopUp,_that.notifyHalfSpent,_that.notifyLowBalance,_that.notifyBudgetReached);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? nickname, @JsonKey(includeIfNull: false)  String? brand, @JsonKey(includeIfNull: false)  Map<String, dynamic>? configuration,  CardLockType? ruleType,  String? maxSpendLimit,  String? monthlyLimit,  bool? allowTopUp,  bool? notifyHalfSpent,  bool? notifyLowBalance,  bool? notifyBudgetReached)?  $default,) {final _that = this;
switch (_that) {
case _CreateCardRequest() when $default != null:
return $default(_that.nickname,_that.brand,_that.configuration,_that.ruleType,_that.maxSpendLimit,_that.monthlyLimit,_that.allowTopUp,_that.notifyHalfSpent,_that.notifyLowBalance,_that.notifyBudgetReached);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CreateCardRequest implements CreateCardRequest {
  const _CreateCardRequest({this.nickname, @JsonKey(includeIfNull: false) this.brand, @JsonKey(includeIfNull: false) final  Map<String, dynamic>? configuration, this.ruleType, this.maxSpendLimit, this.monthlyLimit, this.allowTopUp, this.notifyHalfSpent, this.notifyLowBalance, this.notifyBudgetReached}): _configuration = configuration;
  factory _CreateCardRequest.fromJson(Map<String, dynamic> json) => _$CreateCardRequestFromJson(json);

@override final  String? nickname;
@override@JsonKey(includeIfNull: false) final  String? brand;
 final  Map<String, dynamic>? _configuration;
@override@JsonKey(includeIfNull: false) Map<String, dynamic>? get configuration {
  final value = _configuration;
  if (value == null) return null;
  if (_configuration is EqualUnmodifiableMapView) return _configuration;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

@override final  CardLockType? ruleType;
@override final  String? maxSpendLimit;
@override final  String? monthlyLimit;
@override final  bool? allowTopUp;
@override final  bool? notifyHalfSpent;
@override final  bool? notifyLowBalance;
@override final  bool? notifyBudgetReached;

/// Create a copy of CreateCardRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CreateCardRequestCopyWith<_CreateCardRequest> get copyWith => __$CreateCardRequestCopyWithImpl<_CreateCardRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CreateCardRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CreateCardRequest&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.brand, brand) || other.brand == brand)&&const DeepCollectionEquality().equals(other._configuration, _configuration)&&(identical(other.ruleType, ruleType) || other.ruleType == ruleType)&&(identical(other.maxSpendLimit, maxSpendLimit) || other.maxSpendLimit == maxSpendLimit)&&(identical(other.monthlyLimit, monthlyLimit) || other.monthlyLimit == monthlyLimit)&&(identical(other.allowTopUp, allowTopUp) || other.allowTopUp == allowTopUp)&&(identical(other.notifyHalfSpent, notifyHalfSpent) || other.notifyHalfSpent == notifyHalfSpent)&&(identical(other.notifyLowBalance, notifyLowBalance) || other.notifyLowBalance == notifyLowBalance)&&(identical(other.notifyBudgetReached, notifyBudgetReached) || other.notifyBudgetReached == notifyBudgetReached));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,nickname,brand,const DeepCollectionEquality().hash(_configuration),ruleType,maxSpendLimit,monthlyLimit,allowTopUp,notifyHalfSpent,notifyLowBalance,notifyBudgetReached);

@override
String toString() {
  return 'CreateCardRequest(nickname: $nickname, brand: $brand, configuration: $configuration, ruleType: $ruleType, maxSpendLimit: $maxSpendLimit, monthlyLimit: $monthlyLimit, allowTopUp: $allowTopUp, notifyHalfSpent: $notifyHalfSpent, notifyLowBalance: $notifyLowBalance, notifyBudgetReached: $notifyBudgetReached)';
}


}

/// @nodoc
abstract mixin class _$CreateCardRequestCopyWith<$Res> implements $CreateCardRequestCopyWith<$Res> {
  factory _$CreateCardRequestCopyWith(_CreateCardRequest value, $Res Function(_CreateCardRequest) _then) = __$CreateCardRequestCopyWithImpl;
@override @useResult
$Res call({
 String? nickname,@JsonKey(includeIfNull: false) String? brand,@JsonKey(includeIfNull: false) Map<String, dynamic>? configuration, CardLockType? ruleType, String? maxSpendLimit, String? monthlyLimit, bool? allowTopUp, bool? notifyHalfSpent, bool? notifyLowBalance, bool? notifyBudgetReached
});




}
/// @nodoc
class __$CreateCardRequestCopyWithImpl<$Res>
    implements _$CreateCardRequestCopyWith<$Res> {
  __$CreateCardRequestCopyWithImpl(this._self, this._then);

  final _CreateCardRequest _self;
  final $Res Function(_CreateCardRequest) _then;

/// Create a copy of CreateCardRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? nickname = freezed,Object? brand = freezed,Object? configuration = freezed,Object? ruleType = freezed,Object? maxSpendLimit = freezed,Object? monthlyLimit = freezed,Object? allowTopUp = freezed,Object? notifyHalfSpent = freezed,Object? notifyLowBalance = freezed,Object? notifyBudgetReached = freezed,}) {
  return _then(_CreateCardRequest(
nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,configuration: freezed == configuration ? _self._configuration : configuration // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,ruleType: freezed == ruleType ? _self.ruleType : ruleType // ignore: cast_nullable_to_non_nullable
as CardLockType?,maxSpendLimit: freezed == maxSpendLimit ? _self.maxSpendLimit : maxSpendLimit // ignore: cast_nullable_to_non_nullable
as String?,monthlyLimit: freezed == monthlyLimit ? _self.monthlyLimit : monthlyLimit // ignore: cast_nullable_to_non_nullable
as String?,allowTopUp: freezed == allowTopUp ? _self.allowTopUp : allowTopUp // ignore: cast_nullable_to_non_nullable
as bool?,notifyHalfSpent: freezed == notifyHalfSpent ? _self.notifyHalfSpent : notifyHalfSpent // ignore: cast_nullable_to_non_nullable
as bool?,notifyLowBalance: freezed == notifyLowBalance ? _self.notifyLowBalance : notifyLowBalance // ignore: cast_nullable_to_non_nullable
as bool?,notifyBudgetReached: freezed == notifyBudgetReached ? _self.notifyBudgetReached : notifyBudgetReached // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$AddLockRequest {

 CardLockType get lockType; Map<String, dynamic> get config; bool get isActive;
/// Create a copy of AddLockRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddLockRequestCopyWith<AddLockRequest> get copyWith => _$AddLockRequestCopyWithImpl<AddLockRequest>(this as AddLockRequest, _$identity);

  /// Serializes this AddLockRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddLockRequest&&(identical(other.lockType, lockType) || other.lockType == lockType)&&const DeepCollectionEquality().equals(other.config, config)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,lockType,const DeepCollectionEquality().hash(config),isActive);

@override
String toString() {
  return 'AddLockRequest(lockType: $lockType, config: $config, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class $AddLockRequestCopyWith<$Res>  {
  factory $AddLockRequestCopyWith(AddLockRequest value, $Res Function(AddLockRequest) _then) = _$AddLockRequestCopyWithImpl;
@useResult
$Res call({
 CardLockType lockType, Map<String, dynamic> config, bool isActive
});




}
/// @nodoc
class _$AddLockRequestCopyWithImpl<$Res>
    implements $AddLockRequestCopyWith<$Res> {
  _$AddLockRequestCopyWithImpl(this._self, this._then);

  final AddLockRequest _self;
  final $Res Function(AddLockRequest) _then;

/// Create a copy of AddLockRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lockType = null,Object? config = null,Object? isActive = null,}) {
  return _then(_self.copyWith(
lockType: null == lockType ? _self.lockType : lockType // ignore: cast_nullable_to_non_nullable
as CardLockType,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AddLockRequest].
extension AddLockRequestPatterns on AddLockRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddLockRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddLockRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddLockRequest value)  $default,){
final _that = this;
switch (_that) {
case _AddLockRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddLockRequest value)?  $default,){
final _that = this;
switch (_that) {
case _AddLockRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CardLockType lockType,  Map<String, dynamic> config,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddLockRequest() when $default != null:
return $default(_that.lockType,_that.config,_that.isActive);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CardLockType lockType,  Map<String, dynamic> config,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _AddLockRequest():
return $default(_that.lockType,_that.config,_that.isActive);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CardLockType lockType,  Map<String, dynamic> config,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _AddLockRequest() when $default != null:
return $default(_that.lockType,_that.config,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AddLockRequest extends AddLockRequest {
  const _AddLockRequest({required this.lockType, final  Map<String, dynamic> config = const <String, dynamic>{}, this.isActive = true}): _config = config,super._();
  factory _AddLockRequest.fromJson(Map<String, dynamic> json) => _$AddLockRequestFromJson(json);

@override final  CardLockType lockType;
 final  Map<String, dynamic> _config;
@override@JsonKey() Map<String, dynamic> get config {
  if (_config is EqualUnmodifiableMapView) return _config;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_config);
}

@override@JsonKey() final  bool isActive;

/// Create a copy of AddLockRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddLockRequestCopyWith<_AddLockRequest> get copyWith => __$AddLockRequestCopyWithImpl<_AddLockRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddLockRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddLockRequest&&(identical(other.lockType, lockType) || other.lockType == lockType)&&const DeepCollectionEquality().equals(other._config, _config)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,lockType,const DeepCollectionEquality().hash(_config),isActive);

@override
String toString() {
  return 'AddLockRequest(lockType: $lockType, config: $config, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$AddLockRequestCopyWith<$Res> implements $AddLockRequestCopyWith<$Res> {
  factory _$AddLockRequestCopyWith(_AddLockRequest value, $Res Function(_AddLockRequest) _then) = __$AddLockRequestCopyWithImpl;
@override @useResult
$Res call({
 CardLockType lockType, Map<String, dynamic> config, bool isActive
});




}
/// @nodoc
class __$AddLockRequestCopyWithImpl<$Res>
    implements _$AddLockRequestCopyWith<$Res> {
  __$AddLockRequestCopyWithImpl(this._self, this._then);

  final _AddLockRequest _self;
  final $Res Function(_AddLockRequest) _then;

/// Create a copy of AddLockRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lockType = null,Object? config = null,Object? isActive = null,}) {
  return _then(_AddLockRequest(
lockType: null == lockType ? _self.lockType : lockType // ignore: cast_nullable_to_non_nullable
as CardLockType,config: null == config ? _self._config : config // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$AddMerchantRequest {

 String get merchantName; String? get merchantCode;
/// Create a copy of AddMerchantRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddMerchantRequestCopyWith<AddMerchantRequest> get copyWith => _$AddMerchantRequestCopyWithImpl<AddMerchantRequest>(this as AddMerchantRequest, _$identity);

  /// Serializes this AddMerchantRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddMerchantRequest&&(identical(other.merchantName, merchantName) || other.merchantName == merchantName)&&(identical(other.merchantCode, merchantCode) || other.merchantCode == merchantCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,merchantName,merchantCode);

@override
String toString() {
  return 'AddMerchantRequest(merchantName: $merchantName, merchantCode: $merchantCode)';
}


}

/// @nodoc
abstract mixin class $AddMerchantRequestCopyWith<$Res>  {
  factory $AddMerchantRequestCopyWith(AddMerchantRequest value, $Res Function(AddMerchantRequest) _then) = _$AddMerchantRequestCopyWithImpl;
@useResult
$Res call({
 String merchantName, String? merchantCode
});




}
/// @nodoc
class _$AddMerchantRequestCopyWithImpl<$Res>
    implements $AddMerchantRequestCopyWith<$Res> {
  _$AddMerchantRequestCopyWithImpl(this._self, this._then);

  final AddMerchantRequest _self;
  final $Res Function(AddMerchantRequest) _then;

/// Create a copy of AddMerchantRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? merchantName = null,Object? merchantCode = freezed,}) {
  return _then(_self.copyWith(
merchantName: null == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String,merchantCode: freezed == merchantCode ? _self.merchantCode : merchantCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AddMerchantRequest].
extension AddMerchantRequestPatterns on AddMerchantRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddMerchantRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddMerchantRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddMerchantRequest value)  $default,){
final _that = this;
switch (_that) {
case _AddMerchantRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddMerchantRequest value)?  $default,){
final _that = this;
switch (_that) {
case _AddMerchantRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String merchantName,  String? merchantCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddMerchantRequest() when $default != null:
return $default(_that.merchantName,_that.merchantCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String merchantName,  String? merchantCode)  $default,) {final _that = this;
switch (_that) {
case _AddMerchantRequest():
return $default(_that.merchantName,_that.merchantCode);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String merchantName,  String? merchantCode)?  $default,) {final _that = this;
switch (_that) {
case _AddMerchantRequest() when $default != null:
return $default(_that.merchantName,_that.merchantCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AddMerchantRequest implements AddMerchantRequest {
  const _AddMerchantRequest({required this.merchantName, this.merchantCode});
  factory _AddMerchantRequest.fromJson(Map<String, dynamic> json) => _$AddMerchantRequestFromJson(json);

@override final  String merchantName;
@override final  String? merchantCode;

/// Create a copy of AddMerchantRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddMerchantRequestCopyWith<_AddMerchantRequest> get copyWith => __$AddMerchantRequestCopyWithImpl<_AddMerchantRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddMerchantRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddMerchantRequest&&(identical(other.merchantName, merchantName) || other.merchantName == merchantName)&&(identical(other.merchantCode, merchantCode) || other.merchantCode == merchantCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,merchantName,merchantCode);

@override
String toString() {
  return 'AddMerchantRequest(merchantName: $merchantName, merchantCode: $merchantCode)';
}


}

/// @nodoc
abstract mixin class _$AddMerchantRequestCopyWith<$Res> implements $AddMerchantRequestCopyWith<$Res> {
  factory _$AddMerchantRequestCopyWith(_AddMerchantRequest value, $Res Function(_AddMerchantRequest) _then) = __$AddMerchantRequestCopyWithImpl;
@override @useResult
$Res call({
 String merchantName, String? merchantCode
});




}
/// @nodoc
class __$AddMerchantRequestCopyWithImpl<$Res>
    implements _$AddMerchantRequestCopyWith<$Res> {
  __$AddMerchantRequestCopyWithImpl(this._self, this._then);

  final _AddMerchantRequest _self;
  final $Res Function(_AddMerchantRequest) _then;

/// Create a copy of AddMerchantRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? merchantName = null,Object? merchantCode = freezed,}) {
  return _then(_AddMerchantRequest(
merchantName: null == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String,merchantCode: freezed == merchantCode ? _self.merchantCode : merchantCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$AddCategoryRequest {

 CardRestrictedCategory get category; bool get isAllowed;
/// Create a copy of AddCategoryRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddCategoryRequestCopyWith<AddCategoryRequest> get copyWith => _$AddCategoryRequestCopyWithImpl<AddCategoryRequest>(this as AddCategoryRequest, _$identity);

  /// Serializes this AddCategoryRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddCategoryRequest&&(identical(other.category, category) || other.category == category)&&(identical(other.isAllowed, isAllowed) || other.isAllowed == isAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,category,isAllowed);

@override
String toString() {
  return 'AddCategoryRequest(category: $category, isAllowed: $isAllowed)';
}


}

/// @nodoc
abstract mixin class $AddCategoryRequestCopyWith<$Res>  {
  factory $AddCategoryRequestCopyWith(AddCategoryRequest value, $Res Function(AddCategoryRequest) _then) = _$AddCategoryRequestCopyWithImpl;
@useResult
$Res call({
 CardRestrictedCategory category, bool isAllowed
});




}
/// @nodoc
class _$AddCategoryRequestCopyWithImpl<$Res>
    implements $AddCategoryRequestCopyWith<$Res> {
  _$AddCategoryRequestCopyWithImpl(this._self, this._then);

  final AddCategoryRequest _self;
  final $Res Function(AddCategoryRequest) _then;

/// Create a copy of AddCategoryRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? category = null,Object? isAllowed = null,}) {
  return _then(_self.copyWith(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as CardRestrictedCategory,isAllowed: null == isAllowed ? _self.isAllowed : isAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AddCategoryRequest].
extension AddCategoryRequestPatterns on AddCategoryRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddCategoryRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddCategoryRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddCategoryRequest value)  $default,){
final _that = this;
switch (_that) {
case _AddCategoryRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddCategoryRequest value)?  $default,){
final _that = this;
switch (_that) {
case _AddCategoryRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CardRestrictedCategory category,  bool isAllowed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddCategoryRequest() when $default != null:
return $default(_that.category,_that.isAllowed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CardRestrictedCategory category,  bool isAllowed)  $default,) {final _that = this;
switch (_that) {
case _AddCategoryRequest():
return $default(_that.category,_that.isAllowed);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CardRestrictedCategory category,  bool isAllowed)?  $default,) {final _that = this;
switch (_that) {
case _AddCategoryRequest() when $default != null:
return $default(_that.category,_that.isAllowed);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AddCategoryRequest implements AddCategoryRequest {
  const _AddCategoryRequest({required this.category, this.isAllowed = true});
  factory _AddCategoryRequest.fromJson(Map<String, dynamic> json) => _$AddCategoryRequestFromJson(json);

@override final  CardRestrictedCategory category;
@override@JsonKey() final  bool isAllowed;

/// Create a copy of AddCategoryRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddCategoryRequestCopyWith<_AddCategoryRequest> get copyWith => __$AddCategoryRequestCopyWithImpl<_AddCategoryRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddCategoryRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddCategoryRequest&&(identical(other.category, category) || other.category == category)&&(identical(other.isAllowed, isAllowed) || other.isAllowed == isAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,category,isAllowed);

@override
String toString() {
  return 'AddCategoryRequest(category: $category, isAllowed: $isAllowed)';
}


}

/// @nodoc
abstract mixin class _$AddCategoryRequestCopyWith<$Res> implements $AddCategoryRequestCopyWith<$Res> {
  factory _$AddCategoryRequestCopyWith(_AddCategoryRequest value, $Res Function(_AddCategoryRequest) _then) = __$AddCategoryRequestCopyWithImpl;
@override @useResult
$Res call({
 CardRestrictedCategory category, bool isAllowed
});




}
/// @nodoc
class __$AddCategoryRequestCopyWithImpl<$Res>
    implements _$AddCategoryRequestCopyWith<$Res> {
  __$AddCategoryRequestCopyWithImpl(this._self, this._then);

  final _AddCategoryRequest _self;
  final $Res Function(_AddCategoryRequest) _then;

/// Create a copy of AddCategoryRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? category = null,Object? isAllowed = null,}) {
  return _then(_AddCategoryRequest(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as CardRestrictedCategory,isAllowed: null == isAllowed ? _self.isAllowed : isAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
