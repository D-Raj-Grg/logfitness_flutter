// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'membership_freeze.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MembershipFreeze {

 String get id; String get membershipId;// `date` columns: calendar days, pinned to UTC midnight.
@PlainDateConverter() DateTime get frozenOn;/// The resume date chosen when the freeze was booked. Null for a freeze
/// that had no end date (made before 2026-12-09).
@NullablePlainDateConverter() DateTime? get plannedUntil;/// Set when the freeze ends. Null while it is running.
@NullablePlainDateConverter() DateTime? get resumedOn;/// Days paused. Null while the freeze is running; once it ends, exactly
/// what was added to the end date (nothing, for a cancelled membership).
 int? get days;/// `auto`, `staff` or `cancelled`; null while running. Kept as the text
/// the column holds -- it is a `check` list, not a Postgres enum -- so a
/// value a newer backend adds still decodes and reads as "--".
 String? get endedBy; String? get notes; DateTime get createdAt;/// The plan this freeze paused, from the embedded membership row. Null
/// when the embed came back empty.
 String? get planName;
/// Create a copy of MembershipFreeze
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MembershipFreezeCopyWith<MembershipFreeze> get copyWith => _$MembershipFreezeCopyWithImpl<MembershipFreeze>(this as MembershipFreeze, _$identity);

  /// Serializes this MembershipFreeze to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MembershipFreeze&&(identical(other.id, id) || other.id == id)&&(identical(other.membershipId, membershipId) || other.membershipId == membershipId)&&(identical(other.frozenOn, frozenOn) || other.frozenOn == frozenOn)&&(identical(other.plannedUntil, plannedUntil) || other.plannedUntil == plannedUntil)&&(identical(other.resumedOn, resumedOn) || other.resumedOn == resumedOn)&&(identical(other.days, days) || other.days == days)&&(identical(other.endedBy, endedBy) || other.endedBy == endedBy)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.planName, planName) || other.planName == planName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,membershipId,frozenOn,plannedUntil,resumedOn,days,endedBy,notes,createdAt,planName);

@override
String toString() {
  return 'MembershipFreeze(id: $id, membershipId: $membershipId, frozenOn: $frozenOn, plannedUntil: $plannedUntil, resumedOn: $resumedOn, days: $days, endedBy: $endedBy, notes: $notes, createdAt: $createdAt, planName: $planName)';
}


}

/// @nodoc
abstract mixin class $MembershipFreezeCopyWith<$Res>  {
  factory $MembershipFreezeCopyWith(MembershipFreeze value, $Res Function(MembershipFreeze) _then) = _$MembershipFreezeCopyWithImpl;
@useResult
$Res call({
 String id, String membershipId,@PlainDateConverter() DateTime frozenOn,@NullablePlainDateConverter() DateTime? plannedUntil,@NullablePlainDateConverter() DateTime? resumedOn, int? days, String? endedBy, String? notes, DateTime createdAt, String? planName
});




}
/// @nodoc
class _$MembershipFreezeCopyWithImpl<$Res>
    implements $MembershipFreezeCopyWith<$Res> {
  _$MembershipFreezeCopyWithImpl(this._self, this._then);

  final MembershipFreeze _self;
  final $Res Function(MembershipFreeze) _then;

/// Create a copy of MembershipFreeze
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? membershipId = null,Object? frozenOn = null,Object? plannedUntil = freezed,Object? resumedOn = freezed,Object? days = freezed,Object? endedBy = freezed,Object? notes = freezed,Object? createdAt = null,Object? planName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,membershipId: null == membershipId ? _self.membershipId : membershipId // ignore: cast_nullable_to_non_nullable
as String,frozenOn: null == frozenOn ? _self.frozenOn : frozenOn // ignore: cast_nullable_to_non_nullable
as DateTime,plannedUntil: freezed == plannedUntil ? _self.plannedUntil : plannedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,resumedOn: freezed == resumedOn ? _self.resumedOn : resumedOn // ignore: cast_nullable_to_non_nullable
as DateTime?,days: freezed == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int?,endedBy: freezed == endedBy ? _self.endedBy : endedBy // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MembershipFreeze].
extension MembershipFreezePatterns on MembershipFreeze {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MembershipFreeze value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MembershipFreeze() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MembershipFreeze value)  $default,){
final _that = this;
switch (_that) {
case _MembershipFreeze():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MembershipFreeze value)?  $default,){
final _that = this;
switch (_that) {
case _MembershipFreeze() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String membershipId, @PlainDateConverter()  DateTime frozenOn, @NullablePlainDateConverter()  DateTime? plannedUntil, @NullablePlainDateConverter()  DateTime? resumedOn,  int? days,  String? endedBy,  String? notes,  DateTime createdAt,  String? planName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MembershipFreeze() when $default != null:
return $default(_that.id,_that.membershipId,_that.frozenOn,_that.plannedUntil,_that.resumedOn,_that.days,_that.endedBy,_that.notes,_that.createdAt,_that.planName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String membershipId, @PlainDateConverter()  DateTime frozenOn, @NullablePlainDateConverter()  DateTime? plannedUntil, @NullablePlainDateConverter()  DateTime? resumedOn,  int? days,  String? endedBy,  String? notes,  DateTime createdAt,  String? planName)  $default,) {final _that = this;
switch (_that) {
case _MembershipFreeze():
return $default(_that.id,_that.membershipId,_that.frozenOn,_that.plannedUntil,_that.resumedOn,_that.days,_that.endedBy,_that.notes,_that.createdAt,_that.planName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String membershipId, @PlainDateConverter()  DateTime frozenOn, @NullablePlainDateConverter()  DateTime? plannedUntil, @NullablePlainDateConverter()  DateTime? resumedOn,  int? days,  String? endedBy,  String? notes,  DateTime createdAt,  String? planName)?  $default,) {final _that = this;
switch (_that) {
case _MembershipFreeze() when $default != null:
return $default(_that.id,_that.membershipId,_that.frozenOn,_that.plannedUntil,_that.resumedOn,_that.days,_that.endedBy,_that.notes,_that.createdAt,_that.planName);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _MembershipFreeze extends MembershipFreeze {
  const _MembershipFreeze({required this.id, required this.membershipId, @PlainDateConverter() required this.frozenOn, @NullablePlainDateConverter() this.plannedUntil, @NullablePlainDateConverter() this.resumedOn, this.days, this.endedBy, this.notes, required this.createdAt, this.planName}): super._();
  factory _MembershipFreeze.fromJson(Map<String, dynamic> json) => _$MembershipFreezeFromJson(json);

@override final  String id;
@override final  String membershipId;
// `date` columns: calendar days, pinned to UTC midnight.
@override@PlainDateConverter() final  DateTime frozenOn;
/// The resume date chosen when the freeze was booked. Null for a freeze
/// that had no end date (made before 2026-12-09).
@override@NullablePlainDateConverter() final  DateTime? plannedUntil;
/// Set when the freeze ends. Null while it is running.
@override@NullablePlainDateConverter() final  DateTime? resumedOn;
/// Days paused. Null while the freeze is running; once it ends, exactly
/// what was added to the end date (nothing, for a cancelled membership).
@override final  int? days;
/// `auto`, `staff` or `cancelled`; null while running. Kept as the text
/// the column holds -- it is a `check` list, not a Postgres enum -- so a
/// value a newer backend adds still decodes and reads as "--".
@override final  String? endedBy;
@override final  String? notes;
@override final  DateTime createdAt;
/// The plan this freeze paused, from the embedded membership row. Null
/// when the embed came back empty.
@override final  String? planName;

/// Create a copy of MembershipFreeze
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MembershipFreezeCopyWith<_MembershipFreeze> get copyWith => __$MembershipFreezeCopyWithImpl<_MembershipFreeze>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MembershipFreezeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MembershipFreeze&&(identical(other.id, id) || other.id == id)&&(identical(other.membershipId, membershipId) || other.membershipId == membershipId)&&(identical(other.frozenOn, frozenOn) || other.frozenOn == frozenOn)&&(identical(other.plannedUntil, plannedUntil) || other.plannedUntil == plannedUntil)&&(identical(other.resumedOn, resumedOn) || other.resumedOn == resumedOn)&&(identical(other.days, days) || other.days == days)&&(identical(other.endedBy, endedBy) || other.endedBy == endedBy)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.planName, planName) || other.planName == planName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,membershipId,frozenOn,plannedUntil,resumedOn,days,endedBy,notes,createdAt,planName);

@override
String toString() {
  return 'MembershipFreeze(id: $id, membershipId: $membershipId, frozenOn: $frozenOn, plannedUntil: $plannedUntil, resumedOn: $resumedOn, days: $days, endedBy: $endedBy, notes: $notes, createdAt: $createdAt, planName: $planName)';
}


}

/// @nodoc
abstract mixin class _$MembershipFreezeCopyWith<$Res> implements $MembershipFreezeCopyWith<$Res> {
  factory _$MembershipFreezeCopyWith(_MembershipFreeze value, $Res Function(_MembershipFreeze) _then) = __$MembershipFreezeCopyWithImpl;
@override @useResult
$Res call({
 String id, String membershipId,@PlainDateConverter() DateTime frozenOn,@NullablePlainDateConverter() DateTime? plannedUntil,@NullablePlainDateConverter() DateTime? resumedOn, int? days, String? endedBy, String? notes, DateTime createdAt, String? planName
});




}
/// @nodoc
class __$MembershipFreezeCopyWithImpl<$Res>
    implements _$MembershipFreezeCopyWith<$Res> {
  __$MembershipFreezeCopyWithImpl(this._self, this._then);

  final _MembershipFreeze _self;
  final $Res Function(_MembershipFreeze) _then;

/// Create a copy of MembershipFreeze
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? membershipId = null,Object? frozenOn = null,Object? plannedUntil = freezed,Object? resumedOn = freezed,Object? days = freezed,Object? endedBy = freezed,Object? notes = freezed,Object? createdAt = null,Object? planName = freezed,}) {
  return _then(_MembershipFreeze(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,membershipId: null == membershipId ? _self.membershipId : membershipId // ignore: cast_nullable_to_non_nullable
as String,frozenOn: null == frozenOn ? _self.frozenOn : frozenOn // ignore: cast_nullable_to_non_nullable
as DateTime,plannedUntil: freezed == plannedUntil ? _self.plannedUntil : plannedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,resumedOn: freezed == resumedOn ? _self.resumedOn : resumedOn // ignore: cast_nullable_to_non_nullable
as DateTime?,days: freezed == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int?,endedBy: freezed == endedBy ? _self.endedBy : endedBy // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
