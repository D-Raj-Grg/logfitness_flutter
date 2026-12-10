// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_pin.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MemberPinStatus {

 bool get hasPin;/// Set only while the member is locked out after too many wrong PINs.
 DateTime? get lockedUntil; DateTime? get setAt;
/// Create a copy of MemberPinStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberPinStatusCopyWith<MemberPinStatus> get copyWith => _$MemberPinStatusCopyWithImpl<MemberPinStatus>(this as MemberPinStatus, _$identity);

  /// Serializes this MemberPinStatus to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberPinStatus&&(identical(other.hasPin, hasPin) || other.hasPin == hasPin)&&(identical(other.lockedUntil, lockedUntil) || other.lockedUntil == lockedUntil)&&(identical(other.setAt, setAt) || other.setAt == setAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,hasPin,lockedUntil,setAt);

@override
String toString() {
  return 'MemberPinStatus(hasPin: $hasPin, lockedUntil: $lockedUntil, setAt: $setAt)';
}


}

/// @nodoc
abstract mixin class $MemberPinStatusCopyWith<$Res>  {
  factory $MemberPinStatusCopyWith(MemberPinStatus value, $Res Function(MemberPinStatus) _then) = _$MemberPinStatusCopyWithImpl;
@useResult
$Res call({
 bool hasPin, DateTime? lockedUntil, DateTime? setAt
});




}
/// @nodoc
class _$MemberPinStatusCopyWithImpl<$Res>
    implements $MemberPinStatusCopyWith<$Res> {
  _$MemberPinStatusCopyWithImpl(this._self, this._then);

  final MemberPinStatus _self;
  final $Res Function(MemberPinStatus) _then;

/// Create a copy of MemberPinStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? hasPin = null,Object? lockedUntil = freezed,Object? setAt = freezed,}) {
  return _then(_self.copyWith(
hasPin: null == hasPin ? _self.hasPin : hasPin // ignore: cast_nullable_to_non_nullable
as bool,lockedUntil: freezed == lockedUntil ? _self.lockedUntil : lockedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,setAt: freezed == setAt ? _self.setAt : setAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberPinStatus].
extension MemberPinStatusPatterns on MemberPinStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberPinStatus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberPinStatus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberPinStatus value)  $default,){
final _that = this;
switch (_that) {
case _MemberPinStatus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberPinStatus value)?  $default,){
final _that = this;
switch (_that) {
case _MemberPinStatus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool hasPin,  DateTime? lockedUntil,  DateTime? setAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberPinStatus() when $default != null:
return $default(_that.hasPin,_that.lockedUntil,_that.setAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool hasPin,  DateTime? lockedUntil,  DateTime? setAt)  $default,) {final _that = this;
switch (_that) {
case _MemberPinStatus():
return $default(_that.hasPin,_that.lockedUntil,_that.setAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool hasPin,  DateTime? lockedUntil,  DateTime? setAt)?  $default,) {final _that = this;
switch (_that) {
case _MemberPinStatus() when $default != null:
return $default(_that.hasPin,_that.lockedUntil,_that.setAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _MemberPinStatus implements MemberPinStatus {
  const _MemberPinStatus({this.hasPin = false, this.lockedUntil, this.setAt});
  factory _MemberPinStatus.fromJson(Map<String, dynamic> json) => _$MemberPinStatusFromJson(json);

@override@JsonKey() final  bool hasPin;
/// Set only while the member is locked out after too many wrong PINs.
@override final  DateTime? lockedUntil;
@override final  DateTime? setAt;

/// Create a copy of MemberPinStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberPinStatusCopyWith<_MemberPinStatus> get copyWith => __$MemberPinStatusCopyWithImpl<_MemberPinStatus>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MemberPinStatusToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberPinStatus&&(identical(other.hasPin, hasPin) || other.hasPin == hasPin)&&(identical(other.lockedUntil, lockedUntil) || other.lockedUntil == lockedUntil)&&(identical(other.setAt, setAt) || other.setAt == setAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,hasPin,lockedUntil,setAt);

@override
String toString() {
  return 'MemberPinStatus(hasPin: $hasPin, lockedUntil: $lockedUntil, setAt: $setAt)';
}


}

/// @nodoc
abstract mixin class _$MemberPinStatusCopyWith<$Res> implements $MemberPinStatusCopyWith<$Res> {
  factory _$MemberPinStatusCopyWith(_MemberPinStatus value, $Res Function(_MemberPinStatus) _then) = __$MemberPinStatusCopyWithImpl;
@override @useResult
$Res call({
 bool hasPin, DateTime? lockedUntil, DateTime? setAt
});




}
/// @nodoc
class __$MemberPinStatusCopyWithImpl<$Res>
    implements _$MemberPinStatusCopyWith<$Res> {
  __$MemberPinStatusCopyWithImpl(this._self, this._then);

  final _MemberPinStatus _self;
  final $Res Function(_MemberPinStatus) _then;

/// Create a copy of MemberPinStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? hasPin = null,Object? lockedUntil = freezed,Object? setAt = freezed,}) {
  return _then(_MemberPinStatus(
hasPin: null == hasPin ? _self.hasPin : hasPin // ignore: cast_nullable_to_non_nullable
as bool,lockedUntil: freezed == lockedUntil ? _self.lockedUntil : lockedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,setAt: freezed == setAt ? _self.setAt : setAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
