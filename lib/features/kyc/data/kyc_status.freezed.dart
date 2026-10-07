// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'kyc_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$KycStatus {

 String get status; bool get bvnVerified; bool get ninVerified; bool get identityVerified; DateTime? get bvnVerifiedAt; DateTime? get ninVerifiedAt;
/// Create a copy of KycStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$KycStatusCopyWith<KycStatus> get copyWith => _$KycStatusCopyWithImpl<KycStatus>(this as KycStatus, _$identity);

  /// Serializes this KycStatus to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is KycStatus&&(identical(other.status, status) || other.status == status)&&(identical(other.bvnVerified, bvnVerified) || other.bvnVerified == bvnVerified)&&(identical(other.ninVerified, ninVerified) || other.ninVerified == ninVerified)&&(identical(other.identityVerified, identityVerified) || other.identityVerified == identityVerified)&&(identical(other.bvnVerifiedAt, bvnVerifiedAt) || other.bvnVerifiedAt == bvnVerifiedAt)&&(identical(other.ninVerifiedAt, ninVerifiedAt) || other.ninVerifiedAt == ninVerifiedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,bvnVerified,ninVerified,identityVerified,bvnVerifiedAt,ninVerifiedAt);

@override
String toString() {
  return 'KycStatus(status: $status, bvnVerified: $bvnVerified, ninVerified: $ninVerified, identityVerified: $identityVerified, bvnVerifiedAt: $bvnVerifiedAt, ninVerifiedAt: $ninVerifiedAt)';
}


}

/// @nodoc
abstract mixin class $KycStatusCopyWith<$Res>  {
  factory $KycStatusCopyWith(KycStatus value, $Res Function(KycStatus) _then) = _$KycStatusCopyWithImpl;
@useResult
$Res call({
 String status, bool bvnVerified, bool ninVerified, bool identityVerified, DateTime? bvnVerifiedAt, DateTime? ninVerifiedAt
});




}
/// @nodoc
class _$KycStatusCopyWithImpl<$Res>
    implements $KycStatusCopyWith<$Res> {
  _$KycStatusCopyWithImpl(this._self, this._then);

  final KycStatus _self;
  final $Res Function(KycStatus) _then;

/// Create a copy of KycStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? bvnVerified = null,Object? ninVerified = null,Object? identityVerified = null,Object? bvnVerifiedAt = freezed,Object? ninVerifiedAt = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,bvnVerified: null == bvnVerified ? _self.bvnVerified : bvnVerified // ignore: cast_nullable_to_non_nullable
as bool,ninVerified: null == ninVerified ? _self.ninVerified : ninVerified // ignore: cast_nullable_to_non_nullable
as bool,identityVerified: null == identityVerified ? _self.identityVerified : identityVerified // ignore: cast_nullable_to_non_nullable
as bool,bvnVerifiedAt: freezed == bvnVerifiedAt ? _self.bvnVerifiedAt : bvnVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,ninVerifiedAt: freezed == ninVerifiedAt ? _self.ninVerifiedAt : ninVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [KycStatus].
extension KycStatusPatterns on KycStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _KycStatus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _KycStatus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _KycStatus value)  $default,){
final _that = this;
switch (_that) {
case _KycStatus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _KycStatus value)?  $default,){
final _that = this;
switch (_that) {
case _KycStatus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String status,  bool bvnVerified,  bool ninVerified,  bool identityVerified,  DateTime? bvnVerifiedAt,  DateTime? ninVerifiedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _KycStatus() when $default != null:
return $default(_that.status,_that.bvnVerified,_that.ninVerified,_that.identityVerified,_that.bvnVerifiedAt,_that.ninVerifiedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String status,  bool bvnVerified,  bool ninVerified,  bool identityVerified,  DateTime? bvnVerifiedAt,  DateTime? ninVerifiedAt)  $default,) {final _that = this;
switch (_that) {
case _KycStatus():
return $default(_that.status,_that.bvnVerified,_that.ninVerified,_that.identityVerified,_that.bvnVerifiedAt,_that.ninVerifiedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String status,  bool bvnVerified,  bool ninVerified,  bool identityVerified,  DateTime? bvnVerifiedAt,  DateTime? ninVerifiedAt)?  $default,) {final _that = this;
switch (_that) {
case _KycStatus() when $default != null:
return $default(_that.status,_that.bvnVerified,_that.ninVerified,_that.identityVerified,_that.bvnVerifiedAt,_that.ninVerifiedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _KycStatus extends KycStatus {
  const _KycStatus({required this.status, this.bvnVerified = false, this.ninVerified = false, this.identityVerified = false, this.bvnVerifiedAt, this.ninVerifiedAt}): super._();
  factory _KycStatus.fromJson(Map<String, dynamic> json) => _$KycStatusFromJson(json);

@override final  String status;
@override@JsonKey() final  bool bvnVerified;
@override@JsonKey() final  bool ninVerified;
@override@JsonKey() final  bool identityVerified;
@override final  DateTime? bvnVerifiedAt;
@override final  DateTime? ninVerifiedAt;

/// Create a copy of KycStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$KycStatusCopyWith<_KycStatus> get copyWith => __$KycStatusCopyWithImpl<_KycStatus>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$KycStatusToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _KycStatus&&(identical(other.status, status) || other.status == status)&&(identical(other.bvnVerified, bvnVerified) || other.bvnVerified == bvnVerified)&&(identical(other.ninVerified, ninVerified) || other.ninVerified == ninVerified)&&(identical(other.identityVerified, identityVerified) || other.identityVerified == identityVerified)&&(identical(other.bvnVerifiedAt, bvnVerifiedAt) || other.bvnVerifiedAt == bvnVerifiedAt)&&(identical(other.ninVerifiedAt, ninVerifiedAt) || other.ninVerifiedAt == ninVerifiedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,bvnVerified,ninVerified,identityVerified,bvnVerifiedAt,ninVerifiedAt);

@override
String toString() {
  return 'KycStatus(status: $status, bvnVerified: $bvnVerified, ninVerified: $ninVerified, identityVerified: $identityVerified, bvnVerifiedAt: $bvnVerifiedAt, ninVerifiedAt: $ninVerifiedAt)';
}


}

/// @nodoc
abstract mixin class _$KycStatusCopyWith<$Res> implements $KycStatusCopyWith<$Res> {
  factory _$KycStatusCopyWith(_KycStatus value, $Res Function(_KycStatus) _then) = __$KycStatusCopyWithImpl;
@override @useResult
$Res call({
 String status, bool bvnVerified, bool ninVerified, bool identityVerified, DateTime? bvnVerifiedAt, DateTime? ninVerifiedAt
});




}
/// @nodoc
class __$KycStatusCopyWithImpl<$Res>
    implements _$KycStatusCopyWith<$Res> {
  __$KycStatusCopyWithImpl(this._self, this._then);

  final _KycStatus _self;
  final $Res Function(_KycStatus) _then;

/// Create a copy of KycStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? bvnVerified = null,Object? ninVerified = null,Object? identityVerified = null,Object? bvnVerifiedAt = freezed,Object? ninVerifiedAt = freezed,}) {
  return _then(_KycStatus(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,bvnVerified: null == bvnVerified ? _self.bvnVerified : bvnVerified // ignore: cast_nullable_to_non_nullable
as bool,ninVerified: null == ninVerified ? _self.ninVerified : ninVerified // ignore: cast_nullable_to_non_nullable
as bool,identityVerified: null == identityVerified ? _self.identityVerified : identityVerified // ignore: cast_nullable_to_non_nullable
as bool,bvnVerifiedAt: freezed == bvnVerifiedAt ? _self.bvnVerifiedAt : bvnVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,ninVerifiedAt: freezed == ninVerifiedAt ? _self.ninVerifiedAt : ninVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
