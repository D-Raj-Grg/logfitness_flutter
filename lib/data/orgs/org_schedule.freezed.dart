// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'org_schedule.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OrgHoliday {

 String get id;@PlainDateConverter() DateTime get onDate; String get name;
/// Create a copy of OrgHoliday
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrgHolidayCopyWith<OrgHoliday> get copyWith => _$OrgHolidayCopyWithImpl<OrgHoliday>(this as OrgHoliday, _$identity);

  /// Serializes this OrgHoliday to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrgHoliday&&(identical(other.id, id) || other.id == id)&&(identical(other.onDate, onDate) || other.onDate == onDate)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,onDate,name);

@override
String toString() {
  return 'OrgHoliday(id: $id, onDate: $onDate, name: $name)';
}


}

/// @nodoc
abstract mixin class $OrgHolidayCopyWith<$Res>  {
  factory $OrgHolidayCopyWith(OrgHoliday value, $Res Function(OrgHoliday) _then) = _$OrgHolidayCopyWithImpl;
@useResult
$Res call({
 String id,@PlainDateConverter() DateTime onDate, String name
});




}
/// @nodoc
class _$OrgHolidayCopyWithImpl<$Res>
    implements $OrgHolidayCopyWith<$Res> {
  _$OrgHolidayCopyWithImpl(this._self, this._then);

  final OrgHoliday _self;
  final $Res Function(OrgHoliday) _then;

/// Create a copy of OrgHoliday
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? onDate = null,Object? name = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,onDate: null == onDate ? _self.onDate : onDate // ignore: cast_nullable_to_non_nullable
as DateTime,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OrgHoliday].
extension OrgHolidayPatterns on OrgHoliday {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrgHoliday value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrgHoliday() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrgHoliday value)  $default,){
final _that = this;
switch (_that) {
case _OrgHoliday():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrgHoliday value)?  $default,){
final _that = this;
switch (_that) {
case _OrgHoliday() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @PlainDateConverter()  DateTime onDate,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrgHoliday() when $default != null:
return $default(_that.id,_that.onDate,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @PlainDateConverter()  DateTime onDate,  String name)  $default,) {final _that = this;
switch (_that) {
case _OrgHoliday():
return $default(_that.id,_that.onDate,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @PlainDateConverter()  DateTime onDate,  String name)?  $default,) {final _that = this;
switch (_that) {
case _OrgHoliday() when $default != null:
return $default(_that.id,_that.onDate,_that.name);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _OrgHoliday implements OrgHoliday {
  const _OrgHoliday({required this.id, @PlainDateConverter() required this.onDate, required this.name});
  factory _OrgHoliday.fromJson(Map<String, dynamic> json) => _$OrgHolidayFromJson(json);

@override final  String id;
@override@PlainDateConverter() final  DateTime onDate;
@override final  String name;

/// Create a copy of OrgHoliday
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrgHolidayCopyWith<_OrgHoliday> get copyWith => __$OrgHolidayCopyWithImpl<_OrgHoliday>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrgHolidayToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrgHoliday&&(identical(other.id, id) || other.id == id)&&(identical(other.onDate, onDate) || other.onDate == onDate)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,onDate,name);

@override
String toString() {
  return 'OrgHoliday(id: $id, onDate: $onDate, name: $name)';
}


}

/// @nodoc
abstract mixin class _$OrgHolidayCopyWith<$Res> implements $OrgHolidayCopyWith<$Res> {
  factory _$OrgHolidayCopyWith(_OrgHoliday value, $Res Function(_OrgHoliday) _then) = __$OrgHolidayCopyWithImpl;
@override @useResult
$Res call({
 String id,@PlainDateConverter() DateTime onDate, String name
});




}
/// @nodoc
class __$OrgHolidayCopyWithImpl<$Res>
    implements _$OrgHolidayCopyWith<$Res> {
  __$OrgHolidayCopyWithImpl(this._self, this._then);

  final _OrgHoliday _self;
  final $Res Function(_OrgHoliday) _then;

/// Create a copy of OrgHoliday
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? onDate = null,Object? name = null,}) {
  return _then(_OrgHoliday(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,onDate: null == onDate ? _self.onDate : onDate // ignore: cast_nullable_to_non_nullable
as DateTime,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
