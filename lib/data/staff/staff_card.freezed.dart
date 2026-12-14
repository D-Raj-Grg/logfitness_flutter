// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'staff_card.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StaffCard {

 String get id; String get orgId; String get staffId;/// Upper-case hex, 8 to 20 characters -- the column's own check.
 String get cardUid; String? get assignedBy; DateTime get assignedAt; DateTime? get revokedAt; String? get revokedBy; String? get revokeReason;@JsonKey(readValue: _readAssignerName) String? get assignerName;
/// Create a copy of StaffCard
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StaffCardCopyWith<StaffCard> get copyWith => _$StaffCardCopyWithImpl<StaffCard>(this as StaffCard, _$identity);

  /// Serializes this StaffCard to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StaffCard&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.staffId, staffId) || other.staffId == staffId)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.assignedBy, assignedBy) || other.assignedBy == assignedBy)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.revokedBy, revokedBy) || other.revokedBy == revokedBy)&&(identical(other.revokeReason, revokeReason) || other.revokeReason == revokeReason)&&(identical(other.assignerName, assignerName) || other.assignerName == assignerName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,staffId,cardUid,assignedBy,assignedAt,revokedAt,revokedBy,revokeReason,assignerName);

@override
String toString() {
  return 'StaffCard(id: $id, orgId: $orgId, staffId: $staffId, cardUid: $cardUid, assignedBy: $assignedBy, assignedAt: $assignedAt, revokedAt: $revokedAt, revokedBy: $revokedBy, revokeReason: $revokeReason, assignerName: $assignerName)';
}


}

/// @nodoc
abstract mixin class $StaffCardCopyWith<$Res>  {
  factory $StaffCardCopyWith(StaffCard value, $Res Function(StaffCard) _then) = _$StaffCardCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, String staffId, String cardUid, String? assignedBy, DateTime assignedAt, DateTime? revokedAt, String? revokedBy, String? revokeReason,@JsonKey(readValue: _readAssignerName) String? assignerName
});




}
/// @nodoc
class _$StaffCardCopyWithImpl<$Res>
    implements $StaffCardCopyWith<$Res> {
  _$StaffCardCopyWithImpl(this._self, this._then);

  final StaffCard _self;
  final $Res Function(StaffCard) _then;

/// Create a copy of StaffCard
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? staffId = null,Object? cardUid = null,Object? assignedBy = freezed,Object? assignedAt = null,Object? revokedAt = freezed,Object? revokedBy = freezed,Object? revokeReason = freezed,Object? assignerName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,staffId: null == staffId ? _self.staffId : staffId // ignore: cast_nullable_to_non_nullable
as String,cardUid: null == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String,assignedBy: freezed == assignedBy ? _self.assignedBy : assignedBy // ignore: cast_nullable_to_non_nullable
as String?,assignedAt: null == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedBy: freezed == revokedBy ? _self.revokedBy : revokedBy // ignore: cast_nullable_to_non_nullable
as String?,revokeReason: freezed == revokeReason ? _self.revokeReason : revokeReason // ignore: cast_nullable_to_non_nullable
as String?,assignerName: freezed == assignerName ? _self.assignerName : assignerName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StaffCard].
extension StaffCardPatterns on StaffCard {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StaffCard value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StaffCard() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StaffCard value)  $default,){
final _that = this;
switch (_that) {
case _StaffCard():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StaffCard value)?  $default,){
final _that = this;
switch (_that) {
case _StaffCard() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  String staffId,  String cardUid,  String? assignedBy,  DateTime assignedAt,  DateTime? revokedAt,  String? revokedBy,  String? revokeReason, @JsonKey(readValue: _readAssignerName)  String? assignerName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StaffCard() when $default != null:
return $default(_that.id,_that.orgId,_that.staffId,_that.cardUid,_that.assignedBy,_that.assignedAt,_that.revokedAt,_that.revokedBy,_that.revokeReason,_that.assignerName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  String staffId,  String cardUid,  String? assignedBy,  DateTime assignedAt,  DateTime? revokedAt,  String? revokedBy,  String? revokeReason, @JsonKey(readValue: _readAssignerName)  String? assignerName)  $default,) {final _that = this;
switch (_that) {
case _StaffCard():
return $default(_that.id,_that.orgId,_that.staffId,_that.cardUid,_that.assignedBy,_that.assignedAt,_that.revokedAt,_that.revokedBy,_that.revokeReason,_that.assignerName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  String staffId,  String cardUid,  String? assignedBy,  DateTime assignedAt,  DateTime? revokedAt,  String? revokedBy,  String? revokeReason, @JsonKey(readValue: _readAssignerName)  String? assignerName)?  $default,) {final _that = this;
switch (_that) {
case _StaffCard() when $default != null:
return $default(_that.id,_that.orgId,_that.staffId,_that.cardUid,_that.assignedBy,_that.assignedAt,_that.revokedAt,_that.revokedBy,_that.revokeReason,_that.assignerName);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _StaffCard extends StaffCard {
  const _StaffCard({required this.id, required this.orgId, required this.staffId, required this.cardUid, this.assignedBy, required this.assignedAt, this.revokedAt, this.revokedBy, this.revokeReason, @JsonKey(readValue: _readAssignerName) this.assignerName}): super._();
  factory _StaffCard.fromJson(Map<String, dynamic> json) => _$StaffCardFromJson(json);

@override final  String id;
@override final  String orgId;
@override final  String staffId;
/// Upper-case hex, 8 to 20 characters -- the column's own check.
@override final  String cardUid;
@override final  String? assignedBy;
@override final  DateTime assignedAt;
@override final  DateTime? revokedAt;
@override final  String? revokedBy;
@override final  String? revokeReason;
@override@JsonKey(readValue: _readAssignerName) final  String? assignerName;

/// Create a copy of StaffCard
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StaffCardCopyWith<_StaffCard> get copyWith => __$StaffCardCopyWithImpl<_StaffCard>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StaffCardToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StaffCard&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.staffId, staffId) || other.staffId == staffId)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.assignedBy, assignedBy) || other.assignedBy == assignedBy)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.revokedBy, revokedBy) || other.revokedBy == revokedBy)&&(identical(other.revokeReason, revokeReason) || other.revokeReason == revokeReason)&&(identical(other.assignerName, assignerName) || other.assignerName == assignerName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,staffId,cardUid,assignedBy,assignedAt,revokedAt,revokedBy,revokeReason,assignerName);

@override
String toString() {
  return 'StaffCard(id: $id, orgId: $orgId, staffId: $staffId, cardUid: $cardUid, assignedBy: $assignedBy, assignedAt: $assignedAt, revokedAt: $revokedAt, revokedBy: $revokedBy, revokeReason: $revokeReason, assignerName: $assignerName)';
}


}

/// @nodoc
abstract mixin class _$StaffCardCopyWith<$Res> implements $StaffCardCopyWith<$Res> {
  factory _$StaffCardCopyWith(_StaffCard value, $Res Function(_StaffCard) _then) = __$StaffCardCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, String staffId, String cardUid, String? assignedBy, DateTime assignedAt, DateTime? revokedAt, String? revokedBy, String? revokeReason,@JsonKey(readValue: _readAssignerName) String? assignerName
});




}
/// @nodoc
class __$StaffCardCopyWithImpl<$Res>
    implements _$StaffCardCopyWith<$Res> {
  __$StaffCardCopyWithImpl(this._self, this._then);

  final _StaffCard _self;
  final $Res Function(_StaffCard) _then;

/// Create a copy of StaffCard
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? staffId = null,Object? cardUid = null,Object? assignedBy = freezed,Object? assignedAt = null,Object? revokedAt = freezed,Object? revokedBy = freezed,Object? revokeReason = freezed,Object? assignerName = freezed,}) {
  return _then(_StaffCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,staffId: null == staffId ? _self.staffId : staffId // ignore: cast_nullable_to_non_nullable
as String,cardUid: null == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String,assignedBy: freezed == assignedBy ? _self.assignedBy : assignedBy // ignore: cast_nullable_to_non_nullable
as String?,assignedAt: null == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedBy: freezed == revokedBy ? _self.revokedBy : revokedBy // ignore: cast_nullable_to_non_nullable
as String?,revokeReason: freezed == revokeReason ? _self.revokeReason : revokeReason // ignore: cast_nullable_to_non_nullable
as String?,assignerName: freezed == assignerName ? _self.assignerName : assignerName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
