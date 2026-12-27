// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approval_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApprovalItem {

 String get id; String get transactionId; ApprovalStatus get status; String? get notes; DateTime get createdAt; String? get transactionDescription; ApprovalTransactionType? get transactionType; String get amount; String get currency; ApprovalFrequency get frequency; bool get isRecurring; DateTime? get nextOccurrenceDate; bool get thresholdWarning; String? get cardNumberLast4; String? get cardType; DateTime? get cardCreatedAt; String? get cardTotalSpent; String? get cardId; DateTime? get approvalExpiresAt;
/// Create a copy of ApprovalItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApprovalItemCopyWith<ApprovalItem> get copyWith => _$ApprovalItemCopyWithImpl<ApprovalItem>(this as ApprovalItem, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApprovalItem&&(identical(other.id, id) || other.id == id)&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&(identical(other.status, status) || other.status == status)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.transactionDescription, transactionDescription) || other.transactionDescription == transactionDescription)&&(identical(other.transactionType, transactionType) || other.transactionType == transactionType)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.frequency, frequency) || other.frequency == frequency)&&(identical(other.isRecurring, isRecurring) || other.isRecurring == isRecurring)&&(identical(other.nextOccurrenceDate, nextOccurrenceDate) || other.nextOccurrenceDate == nextOccurrenceDate)&&(identical(other.thresholdWarning, thresholdWarning) || other.thresholdWarning == thresholdWarning)&&(identical(other.cardNumberLast4, cardNumberLast4) || other.cardNumberLast4 == cardNumberLast4)&&(identical(other.cardType, cardType) || other.cardType == cardType)&&(identical(other.cardCreatedAt, cardCreatedAt) || other.cardCreatedAt == cardCreatedAt)&&(identical(other.cardTotalSpent, cardTotalSpent) || other.cardTotalSpent == cardTotalSpent)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.approvalExpiresAt, approvalExpiresAt) || other.approvalExpiresAt == approvalExpiresAt));
}


@override
int get hashCode => Object.hashAll([runtimeType,id,transactionId,status,notes,createdAt,transactionDescription,transactionType,amount,currency,frequency,isRecurring,nextOccurrenceDate,thresholdWarning,cardNumberLast4,cardType,cardCreatedAt,cardTotalSpent,cardId,approvalExpiresAt]);

@override
String toString() {
  return 'ApprovalItem(id: $id, transactionId: $transactionId, status: $status, notes: $notes, createdAt: $createdAt, transactionDescription: $transactionDescription, transactionType: $transactionType, amount: $amount, currency: $currency, frequency: $frequency, isRecurring: $isRecurring, nextOccurrenceDate: $nextOccurrenceDate, thresholdWarning: $thresholdWarning, cardNumberLast4: $cardNumberLast4, cardType: $cardType, cardCreatedAt: $cardCreatedAt, cardTotalSpent: $cardTotalSpent, cardId: $cardId, approvalExpiresAt: $approvalExpiresAt)';
}


}

/// @nodoc
abstract mixin class $ApprovalItemCopyWith<$Res>  {
  factory $ApprovalItemCopyWith(ApprovalItem value, $Res Function(ApprovalItem) _then) = _$ApprovalItemCopyWithImpl;
@useResult
$Res call({
 String id, String transactionId, ApprovalStatus status, String? notes, DateTime createdAt, String? transactionDescription, ApprovalTransactionType? transactionType, String amount, String currency, ApprovalFrequency frequency, bool isRecurring, DateTime? nextOccurrenceDate, bool thresholdWarning, String? cardNumberLast4, String? cardType, DateTime? cardCreatedAt, String? cardTotalSpent, String? cardId, DateTime? approvalExpiresAt
});




}
/// @nodoc
class _$ApprovalItemCopyWithImpl<$Res>
    implements $ApprovalItemCopyWith<$Res> {
  _$ApprovalItemCopyWithImpl(this._self, this._then);

  final ApprovalItem _self;
  final $Res Function(ApprovalItem) _then;

/// Create a copy of ApprovalItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? transactionId = null,Object? status = null,Object? notes = freezed,Object? createdAt = null,Object? transactionDescription = freezed,Object? transactionType = freezed,Object? amount = null,Object? currency = null,Object? frequency = null,Object? isRecurring = null,Object? nextOccurrenceDate = freezed,Object? thresholdWarning = null,Object? cardNumberLast4 = freezed,Object? cardType = freezed,Object? cardCreatedAt = freezed,Object? cardTotalSpent = freezed,Object? cardId = freezed,Object? approvalExpiresAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,transactionId: null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,transactionDescription: freezed == transactionDescription ? _self.transactionDescription : transactionDescription // ignore: cast_nullable_to_non_nullable
as String?,transactionType: freezed == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as ApprovalTransactionType?,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as ApprovalFrequency,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,nextOccurrenceDate: freezed == nextOccurrenceDate ? _self.nextOccurrenceDate : nextOccurrenceDate // ignore: cast_nullable_to_non_nullable
as DateTime?,thresholdWarning: null == thresholdWarning ? _self.thresholdWarning : thresholdWarning // ignore: cast_nullable_to_non_nullable
as bool,cardNumberLast4: freezed == cardNumberLast4 ? _self.cardNumberLast4 : cardNumberLast4 // ignore: cast_nullable_to_non_nullable
as String?,cardType: freezed == cardType ? _self.cardType : cardType // ignore: cast_nullable_to_non_nullable
as String?,cardCreatedAt: freezed == cardCreatedAt ? _self.cardCreatedAt : cardCreatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cardTotalSpent: freezed == cardTotalSpent ? _self.cardTotalSpent : cardTotalSpent // ignore: cast_nullable_to_non_nullable
as String?,cardId: freezed == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String?,approvalExpiresAt: freezed == approvalExpiresAt ? _self.approvalExpiresAt : approvalExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ApprovalItem].
extension ApprovalItemPatterns on ApprovalItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ApprovalItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ApprovalItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ApprovalItem value)  $default,){
final _that = this;
switch (_that) {
case _ApprovalItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ApprovalItem value)?  $default,){
final _that = this;
switch (_that) {
case _ApprovalItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String transactionId,  ApprovalStatus status,  String? notes,  DateTime createdAt,  String? transactionDescription,  ApprovalTransactionType? transactionType,  String amount,  String currency,  ApprovalFrequency frequency,  bool isRecurring,  DateTime? nextOccurrenceDate,  bool thresholdWarning,  String? cardNumberLast4,  String? cardType,  DateTime? cardCreatedAt,  String? cardTotalSpent,  String? cardId,  DateTime? approvalExpiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ApprovalItem() when $default != null:
return $default(_that.id,_that.transactionId,_that.status,_that.notes,_that.createdAt,_that.transactionDescription,_that.transactionType,_that.amount,_that.currency,_that.frequency,_that.isRecurring,_that.nextOccurrenceDate,_that.thresholdWarning,_that.cardNumberLast4,_that.cardType,_that.cardCreatedAt,_that.cardTotalSpent,_that.cardId,_that.approvalExpiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String transactionId,  ApprovalStatus status,  String? notes,  DateTime createdAt,  String? transactionDescription,  ApprovalTransactionType? transactionType,  String amount,  String currency,  ApprovalFrequency frequency,  bool isRecurring,  DateTime? nextOccurrenceDate,  bool thresholdWarning,  String? cardNumberLast4,  String? cardType,  DateTime? cardCreatedAt,  String? cardTotalSpent,  String? cardId,  DateTime? approvalExpiresAt)  $default,) {final _that = this;
switch (_that) {
case _ApprovalItem():
return $default(_that.id,_that.transactionId,_that.status,_that.notes,_that.createdAt,_that.transactionDescription,_that.transactionType,_that.amount,_that.currency,_that.frequency,_that.isRecurring,_that.nextOccurrenceDate,_that.thresholdWarning,_that.cardNumberLast4,_that.cardType,_that.cardCreatedAt,_that.cardTotalSpent,_that.cardId,_that.approvalExpiresAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String transactionId,  ApprovalStatus status,  String? notes,  DateTime createdAt,  String? transactionDescription,  ApprovalTransactionType? transactionType,  String amount,  String currency,  ApprovalFrequency frequency,  bool isRecurring,  DateTime? nextOccurrenceDate,  bool thresholdWarning,  String? cardNumberLast4,  String? cardType,  DateTime? cardCreatedAt,  String? cardTotalSpent,  String? cardId,  DateTime? approvalExpiresAt)?  $default,) {final _that = this;
switch (_that) {
case _ApprovalItem() when $default != null:
return $default(_that.id,_that.transactionId,_that.status,_that.notes,_that.createdAt,_that.transactionDescription,_that.transactionType,_that.amount,_that.currency,_that.frequency,_that.isRecurring,_that.nextOccurrenceDate,_that.thresholdWarning,_that.cardNumberLast4,_that.cardType,_that.cardCreatedAt,_that.cardTotalSpent,_that.cardId,_that.approvalExpiresAt);case _:
  return null;

}
}

}

/// @nodoc


class _ApprovalItem extends ApprovalItem {
  const _ApprovalItem({required this.id, required this.transactionId, required this.status, this.notes, required this.createdAt, this.transactionDescription, this.transactionType, required this.amount, required this.currency, required this.frequency, required this.isRecurring, this.nextOccurrenceDate, required this.thresholdWarning, this.cardNumberLast4, this.cardType, this.cardCreatedAt, this.cardTotalSpent, this.cardId, this.approvalExpiresAt}): super._();
  

@override final  String id;
@override final  String transactionId;
@override final  ApprovalStatus status;
@override final  String? notes;
@override final  DateTime createdAt;
@override final  String? transactionDescription;
@override final  ApprovalTransactionType? transactionType;
@override final  String amount;
@override final  String currency;
@override final  ApprovalFrequency frequency;
@override final  bool isRecurring;
@override final  DateTime? nextOccurrenceDate;
@override final  bool thresholdWarning;
@override final  String? cardNumberLast4;
@override final  String? cardType;
@override final  DateTime? cardCreatedAt;
@override final  String? cardTotalSpent;
@override final  String? cardId;
@override final  DateTime? approvalExpiresAt;

/// Create a copy of ApprovalItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ApprovalItemCopyWith<_ApprovalItem> get copyWith => __$ApprovalItemCopyWithImpl<_ApprovalItem>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ApprovalItem&&(identical(other.id, id) || other.id == id)&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&(identical(other.status, status) || other.status == status)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.transactionDescription, transactionDescription) || other.transactionDescription == transactionDescription)&&(identical(other.transactionType, transactionType) || other.transactionType == transactionType)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.frequency, frequency) || other.frequency == frequency)&&(identical(other.isRecurring, isRecurring) || other.isRecurring == isRecurring)&&(identical(other.nextOccurrenceDate, nextOccurrenceDate) || other.nextOccurrenceDate == nextOccurrenceDate)&&(identical(other.thresholdWarning, thresholdWarning) || other.thresholdWarning == thresholdWarning)&&(identical(other.cardNumberLast4, cardNumberLast4) || other.cardNumberLast4 == cardNumberLast4)&&(identical(other.cardType, cardType) || other.cardType == cardType)&&(identical(other.cardCreatedAt, cardCreatedAt) || other.cardCreatedAt == cardCreatedAt)&&(identical(other.cardTotalSpent, cardTotalSpent) || other.cardTotalSpent == cardTotalSpent)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.approvalExpiresAt, approvalExpiresAt) || other.approvalExpiresAt == approvalExpiresAt));
}


@override
int get hashCode => Object.hashAll([runtimeType,id,transactionId,status,notes,createdAt,transactionDescription,transactionType,amount,currency,frequency,isRecurring,nextOccurrenceDate,thresholdWarning,cardNumberLast4,cardType,cardCreatedAt,cardTotalSpent,cardId,approvalExpiresAt]);

@override
String toString() {
  return 'ApprovalItem(id: $id, transactionId: $transactionId, status: $status, notes: $notes, createdAt: $createdAt, transactionDescription: $transactionDescription, transactionType: $transactionType, amount: $amount, currency: $currency, frequency: $frequency, isRecurring: $isRecurring, nextOccurrenceDate: $nextOccurrenceDate, thresholdWarning: $thresholdWarning, cardNumberLast4: $cardNumberLast4, cardType: $cardType, cardCreatedAt: $cardCreatedAt, cardTotalSpent: $cardTotalSpent, cardId: $cardId, approvalExpiresAt: $approvalExpiresAt)';
}


}

/// @nodoc
abstract mixin class _$ApprovalItemCopyWith<$Res> implements $ApprovalItemCopyWith<$Res> {
  factory _$ApprovalItemCopyWith(_ApprovalItem value, $Res Function(_ApprovalItem) _then) = __$ApprovalItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String transactionId, ApprovalStatus status, String? notes, DateTime createdAt, String? transactionDescription, ApprovalTransactionType? transactionType, String amount, String currency, ApprovalFrequency frequency, bool isRecurring, DateTime? nextOccurrenceDate, bool thresholdWarning, String? cardNumberLast4, String? cardType, DateTime? cardCreatedAt, String? cardTotalSpent, String? cardId, DateTime? approvalExpiresAt
});




}
/// @nodoc
class __$ApprovalItemCopyWithImpl<$Res>
    implements _$ApprovalItemCopyWith<$Res> {
  __$ApprovalItemCopyWithImpl(this._self, this._then);

  final _ApprovalItem _self;
  final $Res Function(_ApprovalItem) _then;

/// Create a copy of ApprovalItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? transactionId = null,Object? status = null,Object? notes = freezed,Object? createdAt = null,Object? transactionDescription = freezed,Object? transactionType = freezed,Object? amount = null,Object? currency = null,Object? frequency = null,Object? isRecurring = null,Object? nextOccurrenceDate = freezed,Object? thresholdWarning = null,Object? cardNumberLast4 = freezed,Object? cardType = freezed,Object? cardCreatedAt = freezed,Object? cardTotalSpent = freezed,Object? cardId = freezed,Object? approvalExpiresAt = freezed,}) {
  return _then(_ApprovalItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,transactionId: null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,transactionDescription: freezed == transactionDescription ? _self.transactionDescription : transactionDescription // ignore: cast_nullable_to_non_nullable
as String?,transactionType: freezed == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as ApprovalTransactionType?,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as ApprovalFrequency,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,nextOccurrenceDate: freezed == nextOccurrenceDate ? _self.nextOccurrenceDate : nextOccurrenceDate // ignore: cast_nullable_to_non_nullable
as DateTime?,thresholdWarning: null == thresholdWarning ? _self.thresholdWarning : thresholdWarning // ignore: cast_nullable_to_non_nullable
as bool,cardNumberLast4: freezed == cardNumberLast4 ? _self.cardNumberLast4 : cardNumberLast4 // ignore: cast_nullable_to_non_nullable
as String?,cardType: freezed == cardType ? _self.cardType : cardType // ignore: cast_nullable_to_non_nullable
as String?,cardCreatedAt: freezed == cardCreatedAt ? _self.cardCreatedAt : cardCreatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cardTotalSpent: freezed == cardTotalSpent ? _self.cardTotalSpent : cardTotalSpent // ignore: cast_nullable_to_non_nullable
as String?,cardId: freezed == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as String?,approvalExpiresAt: freezed == approvalExpiresAt ? _self.approvalExpiresAt : approvalExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
