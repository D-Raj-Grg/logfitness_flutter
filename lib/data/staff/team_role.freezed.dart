// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'team_role.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PermissionDef {

 String get key; String get grp; String get label; int get sort;/// The access levels allowed to carry this key.
 List<StaffRole> get allowedRoles;
/// Create a copy of PermissionDef
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PermissionDefCopyWith<PermissionDef> get copyWith => _$PermissionDefCopyWithImpl<PermissionDef>(this as PermissionDef, _$identity);

  /// Serializes this PermissionDef to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PermissionDef&&(identical(other.key, key) || other.key == key)&&(identical(other.grp, grp) || other.grp == grp)&&(identical(other.label, label) || other.label == label)&&(identical(other.sort, sort) || other.sort == sort)&&const DeepCollectionEquality().equals(other.allowedRoles, allowedRoles));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,key,grp,label,sort,const DeepCollectionEquality().hash(allowedRoles));

@override
String toString() {
  return 'PermissionDef(key: $key, grp: $grp, label: $label, sort: $sort, allowedRoles: $allowedRoles)';
}


}

/// @nodoc
abstract mixin class $PermissionDefCopyWith<$Res>  {
  factory $PermissionDefCopyWith(PermissionDef value, $Res Function(PermissionDef) _then) = _$PermissionDefCopyWithImpl;
@useResult
$Res call({
 String key, String grp, String label, int sort, List<StaffRole> allowedRoles
});




}
/// @nodoc
class _$PermissionDefCopyWithImpl<$Res>
    implements $PermissionDefCopyWith<$Res> {
  _$PermissionDefCopyWithImpl(this._self, this._then);

  final PermissionDef _self;
  final $Res Function(PermissionDef) _then;

/// Create a copy of PermissionDef
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? grp = null,Object? label = null,Object? sort = null,Object? allowedRoles = null,}) {
  return _then(_self.copyWith(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,grp: null == grp ? _self.grp : grp // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,allowedRoles: null == allowedRoles ? _self.allowedRoles : allowedRoles // ignore: cast_nullable_to_non_nullable
as List<StaffRole>,
  ));
}

}


/// Adds pattern-matching-related methods to [PermissionDef].
extension PermissionDefPatterns on PermissionDef {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PermissionDef value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PermissionDef() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PermissionDef value)  $default,){
final _that = this;
switch (_that) {
case _PermissionDef():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PermissionDef value)?  $default,){
final _that = this;
switch (_that) {
case _PermissionDef() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String key,  String grp,  String label,  int sort,  List<StaffRole> allowedRoles)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PermissionDef() when $default != null:
return $default(_that.key,_that.grp,_that.label,_that.sort,_that.allowedRoles);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String key,  String grp,  String label,  int sort,  List<StaffRole> allowedRoles)  $default,) {final _that = this;
switch (_that) {
case _PermissionDef():
return $default(_that.key,_that.grp,_that.label,_that.sort,_that.allowedRoles);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String key,  String grp,  String label,  int sort,  List<StaffRole> allowedRoles)?  $default,) {final _that = this;
switch (_that) {
case _PermissionDef() when $default != null:
return $default(_that.key,_that.grp,_that.label,_that.sort,_that.allowedRoles);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PermissionDef implements PermissionDef {
  const _PermissionDef({required this.key, required this.grp, required this.label, this.sort = 0, required final  List<StaffRole> allowedRoles}): _allowedRoles = allowedRoles;
  factory _PermissionDef.fromJson(Map<String, dynamic> json) => _$PermissionDefFromJson(json);

@override final  String key;
@override final  String grp;
@override final  String label;
@override@JsonKey() final  int sort;
/// The access levels allowed to carry this key.
 final  List<StaffRole> _allowedRoles;
/// The access levels allowed to carry this key.
@override List<StaffRole> get allowedRoles {
  if (_allowedRoles is EqualUnmodifiableListView) return _allowedRoles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allowedRoles);
}


/// Create a copy of PermissionDef
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PermissionDefCopyWith<_PermissionDef> get copyWith => __$PermissionDefCopyWithImpl<_PermissionDef>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PermissionDefToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PermissionDef&&(identical(other.key, key) || other.key == key)&&(identical(other.grp, grp) || other.grp == grp)&&(identical(other.label, label) || other.label == label)&&(identical(other.sort, sort) || other.sort == sort)&&const DeepCollectionEquality().equals(other._allowedRoles, _allowedRoles));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,key,grp,label,sort,const DeepCollectionEquality().hash(_allowedRoles));

@override
String toString() {
  return 'PermissionDef(key: $key, grp: $grp, label: $label, sort: $sort, allowedRoles: $allowedRoles)';
}


}

/// @nodoc
abstract mixin class _$PermissionDefCopyWith<$Res> implements $PermissionDefCopyWith<$Res> {
  factory _$PermissionDefCopyWith(_PermissionDef value, $Res Function(_PermissionDef) _then) = __$PermissionDefCopyWithImpl;
@override @useResult
$Res call({
 String key, String grp, String label, int sort, List<StaffRole> allowedRoles
});




}
/// @nodoc
class __$PermissionDefCopyWithImpl<$Res>
    implements _$PermissionDefCopyWith<$Res> {
  __$PermissionDefCopyWithImpl(this._self, this._then);

  final _PermissionDef _self;
  final $Res Function(_PermissionDef) _then;

/// Create a copy of PermissionDef
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? key = null,Object? grp = null,Object? label = null,Object? sort = null,Object? allowedRoles = null,}) {
  return _then(_PermissionDef(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,grp: null == grp ? _self.grp : grp // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as int,allowedRoles: null == allowedRoles ? _self._allowedRoles : allowedRoles // ignore: cast_nullable_to_non_nullable
as List<StaffRole>,
  ));
}


}

/// @nodoc
mixin _$TeamRole {

 String get id; String get name; String? get description; String get color;/// The access level: fixed for a built-in role, worked out from the keys
/// for a custom one (`staff_roles.base_role`).
 StaffRole get baseRole; bool get isSystem;/// The role's permission keys, as stored (`staff_role_permissions`).
 List<String> get permissions;/// Active staff on this role.
 int get userCount;/// Everyone holding this `role_id`, whatever their status: what a delete
/// moves.
 int get holderCount;
/// Create a copy of TeamRole
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TeamRoleCopyWith<TeamRole> get copyWith => _$TeamRoleCopyWithImpl<TeamRole>(this as TeamRole, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TeamRole&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.color, color) || other.color == color)&&(identical(other.baseRole, baseRole) || other.baseRole == baseRole)&&(identical(other.isSystem, isSystem) || other.isSystem == isSystem)&&const DeepCollectionEquality().equals(other.permissions, permissions)&&(identical(other.userCount, userCount) || other.userCount == userCount)&&(identical(other.holderCount, holderCount) || other.holderCount == holderCount));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,description,color,baseRole,isSystem,const DeepCollectionEquality().hash(permissions),userCount,holderCount);

@override
String toString() {
  return 'TeamRole(id: $id, name: $name, description: $description, color: $color, baseRole: $baseRole, isSystem: $isSystem, permissions: $permissions, userCount: $userCount, holderCount: $holderCount)';
}


}

/// @nodoc
abstract mixin class $TeamRoleCopyWith<$Res>  {
  factory $TeamRoleCopyWith(TeamRole value, $Res Function(TeamRole) _then) = _$TeamRoleCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? description, String color, StaffRole baseRole, bool isSystem, List<String> permissions, int userCount, int holderCount
});




}
/// @nodoc
class _$TeamRoleCopyWithImpl<$Res>
    implements $TeamRoleCopyWith<$Res> {
  _$TeamRoleCopyWithImpl(this._self, this._then);

  final TeamRole _self;
  final $Res Function(TeamRole) _then;

/// Create a copy of TeamRole
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? color = null,Object? baseRole = null,Object? isSystem = null,Object? permissions = null,Object? userCount = null,Object? holderCount = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,baseRole: null == baseRole ? _self.baseRole : baseRole // ignore: cast_nullable_to_non_nullable
as StaffRole,isSystem: null == isSystem ? _self.isSystem : isSystem // ignore: cast_nullable_to_non_nullable
as bool,permissions: null == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>,userCount: null == userCount ? _self.userCount : userCount // ignore: cast_nullable_to_non_nullable
as int,holderCount: null == holderCount ? _self.holderCount : holderCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TeamRole].
extension TeamRolePatterns on TeamRole {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TeamRole value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TeamRole() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TeamRole value)  $default,){
final _that = this;
switch (_that) {
case _TeamRole():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TeamRole value)?  $default,){
final _that = this;
switch (_that) {
case _TeamRole() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String color,  StaffRole baseRole,  bool isSystem,  List<String> permissions,  int userCount,  int holderCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TeamRole() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.color,_that.baseRole,_that.isSystem,_that.permissions,_that.userCount,_that.holderCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String color,  StaffRole baseRole,  bool isSystem,  List<String> permissions,  int userCount,  int holderCount)  $default,) {final _that = this;
switch (_that) {
case _TeamRole():
return $default(_that.id,_that.name,_that.description,_that.color,_that.baseRole,_that.isSystem,_that.permissions,_that.userCount,_that.holderCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? description,  String color,  StaffRole baseRole,  bool isSystem,  List<String> permissions,  int userCount,  int holderCount)?  $default,) {final _that = this;
switch (_that) {
case _TeamRole() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.color,_that.baseRole,_that.isSystem,_that.permissions,_that.userCount,_that.holderCount);case _:
  return null;

}
}

}

/// @nodoc


class _TeamRole implements TeamRole {
  const _TeamRole({required this.id, required this.name, this.description, this.color = 'slate', required this.baseRole, this.isSystem = false, final  List<String> permissions = const <String>[], this.userCount = 0, this.holderCount = 0}): _permissions = permissions;
  

@override final  String id;
@override final  String name;
@override final  String? description;
@override@JsonKey() final  String color;
/// The access level: fixed for a built-in role, worked out from the keys
/// for a custom one (`staff_roles.base_role`).
@override final  StaffRole baseRole;
@override@JsonKey() final  bool isSystem;
/// The role's permission keys, as stored (`staff_role_permissions`).
 final  List<String> _permissions;
/// The role's permission keys, as stored (`staff_role_permissions`).
@override@JsonKey() List<String> get permissions {
  if (_permissions is EqualUnmodifiableListView) return _permissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_permissions);
}

/// Active staff on this role.
@override@JsonKey() final  int userCount;
/// Everyone holding this `role_id`, whatever their status: what a delete
/// moves.
@override@JsonKey() final  int holderCount;

/// Create a copy of TeamRole
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TeamRoleCopyWith<_TeamRole> get copyWith => __$TeamRoleCopyWithImpl<_TeamRole>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TeamRole&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.color, color) || other.color == color)&&(identical(other.baseRole, baseRole) || other.baseRole == baseRole)&&(identical(other.isSystem, isSystem) || other.isSystem == isSystem)&&const DeepCollectionEquality().equals(other._permissions, _permissions)&&(identical(other.userCount, userCount) || other.userCount == userCount)&&(identical(other.holderCount, holderCount) || other.holderCount == holderCount));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,description,color,baseRole,isSystem,const DeepCollectionEquality().hash(_permissions),userCount,holderCount);

@override
String toString() {
  return 'TeamRole(id: $id, name: $name, description: $description, color: $color, baseRole: $baseRole, isSystem: $isSystem, permissions: $permissions, userCount: $userCount, holderCount: $holderCount)';
}


}

/// @nodoc
abstract mixin class _$TeamRoleCopyWith<$Res> implements $TeamRoleCopyWith<$Res> {
  factory _$TeamRoleCopyWith(_TeamRole value, $Res Function(_TeamRole) _then) = __$TeamRoleCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? description, String color, StaffRole baseRole, bool isSystem, List<String> permissions, int userCount, int holderCount
});




}
/// @nodoc
class __$TeamRoleCopyWithImpl<$Res>
    implements _$TeamRoleCopyWith<$Res> {
  __$TeamRoleCopyWithImpl(this._self, this._then);

  final _TeamRole _self;
  final $Res Function(_TeamRole) _then;

/// Create a copy of TeamRole
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? color = null,Object? baseRole = null,Object? isSystem = null,Object? permissions = null,Object? userCount = null,Object? holderCount = null,}) {
  return _then(_TeamRole(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String,baseRole: null == baseRole ? _self.baseRole : baseRole // ignore: cast_nullable_to_non_nullable
as StaffRole,isSystem: null == isSystem ? _self.isSystem : isSystem // ignore: cast_nullable_to_non_nullable
as bool,permissions: null == permissions ? _self._permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>,userCount: null == userCount ? _self.userCount : userCount // ignore: cast_nullable_to_non_nullable
as int,holderCount: null == holderCount ? _self.holderCount : holderCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
