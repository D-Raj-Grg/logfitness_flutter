// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_stock.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CardStock {

 String get id; String get orgId;/// The printed number, 1 to 9999. Unique per org and immutable.
 int get cardNo;/// The chip inside, upper-case hex, once it has been linked.
 String? get cardUid; CardStockStatus get status;/// Why it is lost or retired. Null for a free card.
 String? get statusReason; String? get batchId; String? get designId; String? get createdBy; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of CardStock
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardStockCopyWith<CardStock> get copyWith => _$CardStockCopyWithImpl<CardStock>(this as CardStock, _$identity);

  /// Serializes this CardStock to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardStock&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.status, status) || other.status == status)&&(identical(other.statusReason, statusReason) || other.statusReason == statusReason)&&(identical(other.batchId, batchId) || other.batchId == batchId)&&(identical(other.designId, designId) || other.designId == designId)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,cardNo,cardUid,status,statusReason,batchId,designId,createdBy,createdAt,updatedAt);

@override
String toString() {
  return 'CardStock(id: $id, orgId: $orgId, cardNo: $cardNo, cardUid: $cardUid, status: $status, statusReason: $statusReason, batchId: $batchId, designId: $designId, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $CardStockCopyWith<$Res>  {
  factory $CardStockCopyWith(CardStock value, $Res Function(CardStock) _then) = _$CardStockCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, int cardNo, String? cardUid, CardStockStatus status, String? statusReason, String? batchId, String? designId, String? createdBy, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$CardStockCopyWithImpl<$Res>
    implements $CardStockCopyWith<$Res> {
  _$CardStockCopyWithImpl(this._self, this._then);

  final CardStock _self;
  final $Res Function(CardStock) _then;

/// Create a copy of CardStock
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? cardNo = null,Object? cardUid = freezed,Object? status = null,Object? statusReason = freezed,Object? batchId = freezed,Object? designId = freezed,Object? createdBy = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,cardNo: null == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int,cardUid: freezed == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardStockStatus,statusReason: freezed == statusReason ? _self.statusReason : statusReason // ignore: cast_nullable_to_non_nullable
as String?,batchId: freezed == batchId ? _self.batchId : batchId // ignore: cast_nullable_to_non_nullable
as String?,designId: freezed == designId ? _self.designId : designId // ignore: cast_nullable_to_non_nullable
as String?,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CardStock].
extension CardStockPatterns on CardStock {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardStock value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardStock() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardStock value)  $default,){
final _that = this;
switch (_that) {
case _CardStock():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardStock value)?  $default,){
final _that = this;
switch (_that) {
case _CardStock() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  int cardNo,  String? cardUid,  CardStockStatus status,  String? statusReason,  String? batchId,  String? designId,  String? createdBy,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardStock() when $default != null:
return $default(_that.id,_that.orgId,_that.cardNo,_that.cardUid,_that.status,_that.statusReason,_that.batchId,_that.designId,_that.createdBy,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  int cardNo,  String? cardUid,  CardStockStatus status,  String? statusReason,  String? batchId,  String? designId,  String? createdBy,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _CardStock():
return $default(_that.id,_that.orgId,_that.cardNo,_that.cardUid,_that.status,_that.statusReason,_that.batchId,_that.designId,_that.createdBy,_that.createdAt,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  int cardNo,  String? cardUid,  CardStockStatus status,  String? statusReason,  String? batchId,  String? designId,  String? createdBy,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _CardStock() when $default != null:
return $default(_that.id,_that.orgId,_that.cardNo,_that.cardUid,_that.status,_that.statusReason,_that.batchId,_that.designId,_that.createdBy,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CardStock implements CardStock {
  const _CardStock({required this.id, required this.orgId, required this.cardNo, this.cardUid, required this.status, this.statusReason, this.batchId, this.designId, this.createdBy, required this.createdAt, required this.updatedAt});
  factory _CardStock.fromJson(Map<String, dynamic> json) => _$CardStockFromJson(json);

@override final  String id;
@override final  String orgId;
/// The printed number, 1 to 9999. Unique per org and immutable.
@override final  int cardNo;
/// The chip inside, upper-case hex, once it has been linked.
@override final  String? cardUid;
@override final  CardStockStatus status;
/// Why it is lost or retired. Null for a free card.
@override final  String? statusReason;
@override final  String? batchId;
@override final  String? designId;
@override final  String? createdBy;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of CardStock
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardStockCopyWith<_CardStock> get copyWith => __$CardStockCopyWithImpl<_CardStock>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardStockToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardStock&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.status, status) || other.status == status)&&(identical(other.statusReason, statusReason) || other.statusReason == statusReason)&&(identical(other.batchId, batchId) || other.batchId == batchId)&&(identical(other.designId, designId) || other.designId == designId)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,cardNo,cardUid,status,statusReason,batchId,designId,createdBy,createdAt,updatedAt);

@override
String toString() {
  return 'CardStock(id: $id, orgId: $orgId, cardNo: $cardNo, cardUid: $cardUid, status: $status, statusReason: $statusReason, batchId: $batchId, designId: $designId, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CardStockCopyWith<$Res> implements $CardStockCopyWith<$Res> {
  factory _$CardStockCopyWith(_CardStock value, $Res Function(_CardStock) _then) = __$CardStockCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, int cardNo, String? cardUid, CardStockStatus status, String? statusReason, String? batchId, String? designId, String? createdBy, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$CardStockCopyWithImpl<$Res>
    implements _$CardStockCopyWith<$Res> {
  __$CardStockCopyWithImpl(this._self, this._then);

  final _CardStock _self;
  final $Res Function(_CardStock) _then;

/// Create a copy of CardStock
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? cardNo = null,Object? cardUid = freezed,Object? status = null,Object? statusReason = freezed,Object? batchId = freezed,Object? designId = freezed,Object? createdBy = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_CardStock(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,cardNo: null == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int,cardUid: freezed == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardStockStatus,statusReason: freezed == statusReason ? _self.statusReason : statusReason // ignore: cast_nullable_to_non_nullable
as String?,batchId: freezed == batchId ? _self.batchId : batchId // ignore: cast_nullable_to_non_nullable
as String?,designId: freezed == designId ? _self.designId : designId // ignore: cast_nullable_to_non_nullable
as String?,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$CardStockOverview {

 String get id; String get orgId; int get cardNo;/// `format_card_no(card_no)`: "0004".
 String get cardNoText; String? get cardUid; CardStockStatus get status; String? get statusReason; String? get batchId; String? get designId; String? get createdBy; DateTime get createdAt; DateTime get updatedAt; CardStockHolderKind? get holderKind; CardStockEffectiveStatus get effectiveStatus;/// The member holding the card, when it is a member holding it.
 String? get memberId; String? get memberCode; String? get holderName; DateTime? get assignedAt;
/// Create a copy of CardStockOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardStockOverviewCopyWith<CardStockOverview> get copyWith => _$CardStockOverviewCopyWithImpl<CardStockOverview>(this as CardStockOverview, _$identity);

  /// Serializes this CardStockOverview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardStockOverview&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo)&&(identical(other.cardNoText, cardNoText) || other.cardNoText == cardNoText)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.status, status) || other.status == status)&&(identical(other.statusReason, statusReason) || other.statusReason == statusReason)&&(identical(other.batchId, batchId) || other.batchId == batchId)&&(identical(other.designId, designId) || other.designId == designId)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.holderKind, holderKind) || other.holderKind == holderKind)&&(identical(other.effectiveStatus, effectiveStatus) || other.effectiveStatus == effectiveStatus)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.holderName, holderName) || other.holderName == holderName)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,cardNo,cardNoText,cardUid,status,statusReason,batchId,designId,createdBy,createdAt,updatedAt,holderKind,effectiveStatus,memberId,memberCode,holderName,assignedAt);

@override
String toString() {
  return 'CardStockOverview(id: $id, orgId: $orgId, cardNo: $cardNo, cardNoText: $cardNoText, cardUid: $cardUid, status: $status, statusReason: $statusReason, batchId: $batchId, designId: $designId, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt, holderKind: $holderKind, effectiveStatus: $effectiveStatus, memberId: $memberId, memberCode: $memberCode, holderName: $holderName, assignedAt: $assignedAt)';
}


}

/// @nodoc
abstract mixin class $CardStockOverviewCopyWith<$Res>  {
  factory $CardStockOverviewCopyWith(CardStockOverview value, $Res Function(CardStockOverview) _then) = _$CardStockOverviewCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, int cardNo, String cardNoText, String? cardUid, CardStockStatus status, String? statusReason, String? batchId, String? designId, String? createdBy, DateTime createdAt, DateTime updatedAt, CardStockHolderKind? holderKind, CardStockEffectiveStatus effectiveStatus, String? memberId, String? memberCode, String? holderName, DateTime? assignedAt
});




}
/// @nodoc
class _$CardStockOverviewCopyWithImpl<$Res>
    implements $CardStockOverviewCopyWith<$Res> {
  _$CardStockOverviewCopyWithImpl(this._self, this._then);

  final CardStockOverview _self;
  final $Res Function(CardStockOverview) _then;

/// Create a copy of CardStockOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? cardNo = null,Object? cardNoText = null,Object? cardUid = freezed,Object? status = null,Object? statusReason = freezed,Object? batchId = freezed,Object? designId = freezed,Object? createdBy = freezed,Object? createdAt = null,Object? updatedAt = null,Object? holderKind = freezed,Object? effectiveStatus = null,Object? memberId = freezed,Object? memberCode = freezed,Object? holderName = freezed,Object? assignedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,cardNo: null == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int,cardNoText: null == cardNoText ? _self.cardNoText : cardNoText // ignore: cast_nullable_to_non_nullable
as String,cardUid: freezed == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardStockStatus,statusReason: freezed == statusReason ? _self.statusReason : statusReason // ignore: cast_nullable_to_non_nullable
as String?,batchId: freezed == batchId ? _self.batchId : batchId // ignore: cast_nullable_to_non_nullable
as String?,designId: freezed == designId ? _self.designId : designId // ignore: cast_nullable_to_non_nullable
as String?,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,holderKind: freezed == holderKind ? _self.holderKind : holderKind // ignore: cast_nullable_to_non_nullable
as CardStockHolderKind?,effectiveStatus: null == effectiveStatus ? _self.effectiveStatus : effectiveStatus // ignore: cast_nullable_to_non_nullable
as CardStockEffectiveStatus,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,holderName: freezed == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String?,assignedAt: freezed == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CardStockOverview].
extension CardStockOverviewPatterns on CardStockOverview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardStockOverview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardStockOverview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardStockOverview value)  $default,){
final _that = this;
switch (_that) {
case _CardStockOverview():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardStockOverview value)?  $default,){
final _that = this;
switch (_that) {
case _CardStockOverview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  int cardNo,  String cardNoText,  String? cardUid,  CardStockStatus status,  String? statusReason,  String? batchId,  String? designId,  String? createdBy,  DateTime createdAt,  DateTime updatedAt,  CardStockHolderKind? holderKind,  CardStockEffectiveStatus effectiveStatus,  String? memberId,  String? memberCode,  String? holderName,  DateTime? assignedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardStockOverview() when $default != null:
return $default(_that.id,_that.orgId,_that.cardNo,_that.cardNoText,_that.cardUid,_that.status,_that.statusReason,_that.batchId,_that.designId,_that.createdBy,_that.createdAt,_that.updatedAt,_that.holderKind,_that.effectiveStatus,_that.memberId,_that.memberCode,_that.holderName,_that.assignedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  int cardNo,  String cardNoText,  String? cardUid,  CardStockStatus status,  String? statusReason,  String? batchId,  String? designId,  String? createdBy,  DateTime createdAt,  DateTime updatedAt,  CardStockHolderKind? holderKind,  CardStockEffectiveStatus effectiveStatus,  String? memberId,  String? memberCode,  String? holderName,  DateTime? assignedAt)  $default,) {final _that = this;
switch (_that) {
case _CardStockOverview():
return $default(_that.id,_that.orgId,_that.cardNo,_that.cardNoText,_that.cardUid,_that.status,_that.statusReason,_that.batchId,_that.designId,_that.createdBy,_that.createdAt,_that.updatedAt,_that.holderKind,_that.effectiveStatus,_that.memberId,_that.memberCode,_that.holderName,_that.assignedAt);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  int cardNo,  String cardNoText,  String? cardUid,  CardStockStatus status,  String? statusReason,  String? batchId,  String? designId,  String? createdBy,  DateTime createdAt,  DateTime updatedAt,  CardStockHolderKind? holderKind,  CardStockEffectiveStatus effectiveStatus,  String? memberId,  String? memberCode,  String? holderName,  DateTime? assignedAt)?  $default,) {final _that = this;
switch (_that) {
case _CardStockOverview() when $default != null:
return $default(_that.id,_that.orgId,_that.cardNo,_that.cardNoText,_that.cardUid,_that.status,_that.statusReason,_that.batchId,_that.designId,_that.createdBy,_that.createdAt,_that.updatedAt,_that.holderKind,_that.effectiveStatus,_that.memberId,_that.memberCode,_that.holderName,_that.assignedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CardStockOverview extends CardStockOverview {
  const _CardStockOverview({required this.id, required this.orgId, required this.cardNo, required this.cardNoText, this.cardUid, required this.status, this.statusReason, this.batchId, this.designId, this.createdBy, required this.createdAt, required this.updatedAt, this.holderKind, required this.effectiveStatus, this.memberId, this.memberCode, this.holderName, this.assignedAt}): super._();
  factory _CardStockOverview.fromJson(Map<String, dynamic> json) => _$CardStockOverviewFromJson(json);

@override final  String id;
@override final  String orgId;
@override final  int cardNo;
/// `format_card_no(card_no)`: "0004".
@override final  String cardNoText;
@override final  String? cardUid;
@override final  CardStockStatus status;
@override final  String? statusReason;
@override final  String? batchId;
@override final  String? designId;
@override final  String? createdBy;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;
@override final  CardStockHolderKind? holderKind;
@override final  CardStockEffectiveStatus effectiveStatus;
/// The member holding the card, when it is a member holding it.
@override final  String? memberId;
@override final  String? memberCode;
@override final  String? holderName;
@override final  DateTime? assignedAt;

/// Create a copy of CardStockOverview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardStockOverviewCopyWith<_CardStockOverview> get copyWith => __$CardStockOverviewCopyWithImpl<_CardStockOverview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardStockOverviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardStockOverview&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo)&&(identical(other.cardNoText, cardNoText) || other.cardNoText == cardNoText)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.status, status) || other.status == status)&&(identical(other.statusReason, statusReason) || other.statusReason == statusReason)&&(identical(other.batchId, batchId) || other.batchId == batchId)&&(identical(other.designId, designId) || other.designId == designId)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.holderKind, holderKind) || other.holderKind == holderKind)&&(identical(other.effectiveStatus, effectiveStatus) || other.effectiveStatus == effectiveStatus)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.holderName, holderName) || other.holderName == holderName)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,cardNo,cardNoText,cardUid,status,statusReason,batchId,designId,createdBy,createdAt,updatedAt,holderKind,effectiveStatus,memberId,memberCode,holderName,assignedAt);

@override
String toString() {
  return 'CardStockOverview(id: $id, orgId: $orgId, cardNo: $cardNo, cardNoText: $cardNoText, cardUid: $cardUid, status: $status, statusReason: $statusReason, batchId: $batchId, designId: $designId, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt, holderKind: $holderKind, effectiveStatus: $effectiveStatus, memberId: $memberId, memberCode: $memberCode, holderName: $holderName, assignedAt: $assignedAt)';
}


}

/// @nodoc
abstract mixin class _$CardStockOverviewCopyWith<$Res> implements $CardStockOverviewCopyWith<$Res> {
  factory _$CardStockOverviewCopyWith(_CardStockOverview value, $Res Function(_CardStockOverview) _then) = __$CardStockOverviewCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, int cardNo, String cardNoText, String? cardUid, CardStockStatus status, String? statusReason, String? batchId, String? designId, String? createdBy, DateTime createdAt, DateTime updatedAt, CardStockHolderKind? holderKind, CardStockEffectiveStatus effectiveStatus, String? memberId, String? memberCode, String? holderName, DateTime? assignedAt
});




}
/// @nodoc
class __$CardStockOverviewCopyWithImpl<$Res>
    implements _$CardStockOverviewCopyWith<$Res> {
  __$CardStockOverviewCopyWithImpl(this._self, this._then);

  final _CardStockOverview _self;
  final $Res Function(_CardStockOverview) _then;

/// Create a copy of CardStockOverview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? cardNo = null,Object? cardNoText = null,Object? cardUid = freezed,Object? status = null,Object? statusReason = freezed,Object? batchId = freezed,Object? designId = freezed,Object? createdBy = freezed,Object? createdAt = null,Object? updatedAt = null,Object? holderKind = freezed,Object? effectiveStatus = null,Object? memberId = freezed,Object? memberCode = freezed,Object? holderName = freezed,Object? assignedAt = freezed,}) {
  return _then(_CardStockOverview(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,cardNo: null == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int,cardNoText: null == cardNoText ? _self.cardNoText : cardNoText // ignore: cast_nullable_to_non_nullable
as String,cardUid: freezed == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardStockStatus,statusReason: freezed == statusReason ? _self.statusReason : statusReason // ignore: cast_nullable_to_non_nullable
as String?,batchId: freezed == batchId ? _self.batchId : batchId // ignore: cast_nullable_to_non_nullable
as String?,designId: freezed == designId ? _self.designId : designId // ignore: cast_nullable_to_non_nullable
as String?,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,holderKind: freezed == holderKind ? _self.holderKind : holderKind // ignore: cast_nullable_to_non_nullable
as CardStockHolderKind?,effectiveStatus: null == effectiveStatus ? _self.effectiveStatus : effectiveStatus // ignore: cast_nullable_to_non_nullable
as CardStockEffectiveStatus,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,holderName: freezed == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String?,assignedAt: freezed == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
