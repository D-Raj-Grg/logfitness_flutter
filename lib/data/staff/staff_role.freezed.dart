// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'staff_role.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StaffRoleOption {

 String get id; String get name; String? get description; String get color; StaffRole get baseRole; bool get isSystem;
/// Create a copy of StaffRoleOption
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StaffRoleOptionCopyWith<StaffRoleOption> get copyWith => _$StaffRoleOptionCopyWithImpl<StaffRoleOption>(this as StaffRoleOption, _$identity);

  /// Serializes this StaffRoleOption to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StaffRoleOption&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.color, color) || other.color == color)&&(identical(other.baseRole, baseRole) || other.baseRole == baseRole)&&(identical(other.isSystem, isSystem) || other.isSystem == isSystem));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,description,color,baseRole,isSystem);

@override
String toString() {
  return 'StaffRoleOption(id: $id, name: $name, description: $description, color: $color, baseRole: $baseRole, isSystem: $isSystem)';
}


}

/// @nodoc
abstract mixin class $StaffRoleOptionCopyWith<$Res>  {
  factory $StaffRoleOptionCopyWith(StaffRoleOption value, $Res Function(StaffRoleOption) _then) = _$StaffRoleOptionCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? description, String color, StaffRole baseRole, bool isSystem
});




}
/// @nodoc
class _$StaffRoleOptionCopyWithImpl<$Res>
    implements $StaffRoleOptionCopyWith<$Res> {
  _$StaffRoleOptionCopyWithImpl(this._self, this._then);

  final StaffRoleOption _self;
  final $Res Function(StaffRoleOption) _then;

/// Create a copy of StaffRoleOption
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? color = null,Object? baseRole = null,Object? isSystem = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,baseRole: null == baseRole ? _self.baseRole : baseRole // ignore: cast_nullable_to_non_nullable
as StaffRole,isSystem: null == isSystem ? _self.isSystem : isSystem // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [StaffRoleOption].
extension StaffRoleOptionPatterns on StaffRoleOption {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StaffRoleOption value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StaffRoleOption() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StaffRoleOption value)  $default,){
final _that = this;
switch (_that) {
case _StaffRoleOption():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StaffRoleOption value)?  $default,){
final _that = this;
switch (_that) {
case _StaffRoleOption() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String color,  StaffRole baseRole,  bool isSystem)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StaffRoleOption() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.color,_that.baseRole,_that.isSystem);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String color,  StaffRole baseRole,  bool isSystem)  $default,) {final _that = this;
switch (_that) {
case _StaffRoleOption():
return $default(_that.id,_that.name,_that.description,_that.color,_that.baseRole,_that.isSystem);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? description,  String color,  StaffRole baseRole,  bool isSystem)?  $default,) {final _that = this;
switch (_that) {
case _StaffRoleOption() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.color,_that.baseRole,_that.isSystem);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _StaffRoleOption implements StaffRoleOption {
  const _StaffRoleOption({required this.id, required this.name, this.description, this.color = 'slate', required this.baseRole, this.isSystem = false});
  factory _StaffRoleOption.fromJson(Map<String, dynamic> json) => _$StaffRoleOptionFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? description;
@override@JsonKey() final  String color;
@override final  StaffRole baseRole;
@override@JsonKey() final  bool isSystem;

/// Create a copy of StaffRoleOption
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StaffRoleOptionCopyWith<_StaffRoleOption> get copyWith => __$StaffRoleOptionCopyWithImpl<_StaffRoleOption>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StaffRoleOptionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StaffRoleOption&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.color, color) || other.color == color)&&(identical(other.baseRole, baseRole) || other.baseRole == baseRole)&&(identical(other.isSystem, isSystem) || other.isSystem == isSystem));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,description,color,baseRole,isSystem);

@override
String toString() {
  return 'StaffRoleOption(id: $id, name: $name, description: $description, color: $color, baseRole: $baseRole, isSystem: $isSystem)';
}


}

/// @nodoc
abstract mixin class _$StaffRoleOptionCopyWith<$Res> implements $StaffRoleOptionCopyWith<$Res> {
  factory _$StaffRoleOptionCopyWith(_StaffRoleOption value, $Res Function(_StaffRoleOption) _then) = __$StaffRoleOptionCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? description, String color, StaffRole baseRole, bool isSystem
});




}
/// @nodoc
class __$StaffRoleOptionCopyWithImpl<$Res>
    implements _$StaffRoleOptionCopyWith<$Res> {
  __$StaffRoleOptionCopyWithImpl(this._self, this._then);

  final _StaffRoleOption _self;
  final $Res Function(_StaffRoleOption) _then;

/// Create a copy of StaffRoleOption
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? color = null,Object? baseRole = null,Object? isSystem = null,}) {
  return _then(_StaffRoleOption(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,baseRole: null == baseRole ? _self.baseRole : baseRole // ignore: cast_nullable_to_non_nullable
as StaffRole,isSystem: null == isSystem ? _self.isSystem : isSystem // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
