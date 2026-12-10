// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'attendance_rpc_results.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CheckInMemberSummary {

 String get id; String get fullName; String? get memberCode; String? get phone; String? get photoPath; MemberStatus? get status;
/// Create a copy of CheckInMemberSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckInMemberSummaryCopyWith<CheckInMemberSummary> get copyWith => _$CheckInMemberSummaryCopyWithImpl<CheckInMemberSummary>(this as CheckInMemberSummary, _$identity);

  /// Serializes this CheckInMemberSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckInMemberSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.photoPath, photoPath) || other.photoPath == photoPath)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fullName,memberCode,phone,photoPath,status);

@override
String toString() {
  return 'CheckInMemberSummary(id: $id, fullName: $fullName, memberCode: $memberCode, phone: $phone, photoPath: $photoPath, status: $status)';
}


}

/// @nodoc
abstract mixin class $CheckInMemberSummaryCopyWith<$Res>  {
  factory $CheckInMemberSummaryCopyWith(CheckInMemberSummary value, $Res Function(CheckInMemberSummary) _then) = _$CheckInMemberSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String fullName, String? memberCode, String? phone, String? photoPath, MemberStatus? status
});




}
/// @nodoc
class _$CheckInMemberSummaryCopyWithImpl<$Res>
    implements $CheckInMemberSummaryCopyWith<$Res> {
  _$CheckInMemberSummaryCopyWithImpl(this._self, this._then);

  final CheckInMemberSummary _self;
  final $Res Function(CheckInMemberSummary) _then;

/// Create a copy of CheckInMemberSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fullName = null,Object? memberCode = freezed,Object? phone = freezed,Object? photoPath = freezed,Object? status = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,photoPath: freezed == photoPath ? _self.photoPath : photoPath // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MemberStatus?,
  ));
}

}


/// Adds pattern-matching-related methods to [CheckInMemberSummary].
extension CheckInMemberSummaryPatterns on CheckInMemberSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CheckInMemberSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CheckInMemberSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CheckInMemberSummary value)  $default,){
final _that = this;
switch (_that) {
case _CheckInMemberSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CheckInMemberSummary value)?  $default,){
final _that = this;
switch (_that) {
case _CheckInMemberSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fullName,  String? memberCode,  String? phone,  String? photoPath,  MemberStatus? status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CheckInMemberSummary() when $default != null:
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.photoPath,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fullName,  String? memberCode,  String? phone,  String? photoPath,  MemberStatus? status)  $default,) {final _that = this;
switch (_that) {
case _CheckInMemberSummary():
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.photoPath,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fullName,  String? memberCode,  String? phone,  String? photoPath,  MemberStatus? status)?  $default,) {final _that = this;
switch (_that) {
case _CheckInMemberSummary() when $default != null:
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.photoPath,_that.status);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CheckInMemberSummary implements CheckInMemberSummary {
  const _CheckInMemberSummary({required this.id, required this.fullName, this.memberCode, this.phone, this.photoPath, this.status});
  factory _CheckInMemberSummary.fromJson(Map<String, dynamic> json) => _$CheckInMemberSummaryFromJson(json);

@override final  String id;
@override final  String fullName;
@override final  String? memberCode;
@override final  String? phone;
@override final  String? photoPath;
@override final  MemberStatus? status;

/// Create a copy of CheckInMemberSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckInMemberSummaryCopyWith<_CheckInMemberSummary> get copyWith => __$CheckInMemberSummaryCopyWithImpl<_CheckInMemberSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckInMemberSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckInMemberSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.photoPath, photoPath) || other.photoPath == photoPath)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fullName,memberCode,phone,photoPath,status);

@override
String toString() {
  return 'CheckInMemberSummary(id: $id, fullName: $fullName, memberCode: $memberCode, phone: $phone, photoPath: $photoPath, status: $status)';
}


}

/// @nodoc
abstract mixin class _$CheckInMemberSummaryCopyWith<$Res> implements $CheckInMemberSummaryCopyWith<$Res> {
  factory _$CheckInMemberSummaryCopyWith(_CheckInMemberSummary value, $Res Function(_CheckInMemberSummary) _then) = __$CheckInMemberSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String fullName, String? memberCode, String? phone, String? photoPath, MemberStatus? status
});




}
/// @nodoc
class __$CheckInMemberSummaryCopyWithImpl<$Res>
    implements _$CheckInMemberSummaryCopyWith<$Res> {
  __$CheckInMemberSummaryCopyWithImpl(this._self, this._then);

  final _CheckInMemberSummary _self;
  final $Res Function(_CheckInMemberSummary) _then;

/// Create a copy of CheckInMemberSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fullName = null,Object? memberCode = freezed,Object? phone = freezed,Object? photoPath = freezed,Object? status = freezed,}) {
  return _then(_CheckInMemberSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,photoPath: freezed == photoPath ? _self.photoPath : photoPath // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MemberStatus?,
  ));
}


}


/// @nodoc
mixin _$CheckInBranchSummary {

 String get id; String get name;
/// Create a copy of CheckInBranchSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckInBranchSummaryCopyWith<CheckInBranchSummary> get copyWith => _$CheckInBranchSummaryCopyWithImpl<CheckInBranchSummary>(this as CheckInBranchSummary, _$identity);

  /// Serializes this CheckInBranchSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckInBranchSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name);

@override
String toString() {
  return 'CheckInBranchSummary(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class $CheckInBranchSummaryCopyWith<$Res>  {
  factory $CheckInBranchSummaryCopyWith(CheckInBranchSummary value, $Res Function(CheckInBranchSummary) _then) = _$CheckInBranchSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class _$CheckInBranchSummaryCopyWithImpl<$Res>
    implements $CheckInBranchSummaryCopyWith<$Res> {
  _$CheckInBranchSummaryCopyWithImpl(this._self, this._then);

  final CheckInBranchSummary _self;
  final $Res Function(CheckInBranchSummary) _then;

/// Create a copy of CheckInBranchSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CheckInBranchSummary].
extension CheckInBranchSummaryPatterns on CheckInBranchSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CheckInBranchSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CheckInBranchSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CheckInBranchSummary value)  $default,){
final _that = this;
switch (_that) {
case _CheckInBranchSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CheckInBranchSummary value)?  $default,){
final _that = this;
switch (_that) {
case _CheckInBranchSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CheckInBranchSummary() when $default != null:
return $default(_that.id,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name)  $default,) {final _that = this;
switch (_that) {
case _CheckInBranchSummary():
return $default(_that.id,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name)?  $default,) {final _that = this;
switch (_that) {
case _CheckInBranchSummary() when $default != null:
return $default(_that.id,_that.name);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CheckInBranchSummary implements CheckInBranchSummary {
  const _CheckInBranchSummary({required this.id, required this.name});
  factory _CheckInBranchSummary.fromJson(Map<String, dynamic> json) => _$CheckInBranchSummaryFromJson(json);

@override final  String id;
@override final  String name;

/// Create a copy of CheckInBranchSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckInBranchSummaryCopyWith<_CheckInBranchSummary> get copyWith => __$CheckInBranchSummaryCopyWithImpl<_CheckInBranchSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckInBranchSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckInBranchSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name);

@override
String toString() {
  return 'CheckInBranchSummary(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class _$CheckInBranchSummaryCopyWith<$Res> implements $CheckInBranchSummaryCopyWith<$Res> {
  factory _$CheckInBranchSummaryCopyWith(_CheckInBranchSummary value, $Res Function(_CheckInBranchSummary) _then) = __$CheckInBranchSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class __$CheckInBranchSummaryCopyWithImpl<$Res>
    implements _$CheckInBranchSummaryCopyWith<$Res> {
  __$CheckInBranchSummaryCopyWithImpl(this._self, this._then);

  final _CheckInBranchSummary _self;
  final $Res Function(_CheckInBranchSummary) _then;

/// Create a copy of CheckInBranchSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,}) {
  return _then(_CheckInBranchSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CheckInResult {

 bool get ok; CheckInRefusal? get reason; CheckInBanner? get banner; CheckInMemberSummary? get member; CheckInBranchSummary? get branch;// Money is integer paisa end to end.
 int get duePaisa;
/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckInResultCopyWith<CheckInResult> get copyWith => _$CheckInResultCopyWithImpl<CheckInResult>(this as CheckInResult, _$identity);

  /// Serializes this CheckInResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckInResult&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.banner, banner) || other.banner == banner)&&(identical(other.member, member) || other.member == member)&&(identical(other.branch, branch) || other.branch == branch)&&(identical(other.duePaisa, duePaisa) || other.duePaisa == duePaisa));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,reason,banner,member,branch,duePaisa);

@override
String toString() {
  return 'CheckInResult(ok: $ok, reason: $reason, banner: $banner, member: $member, branch: $branch, duePaisa: $duePaisa)';
}


}

/// @nodoc
abstract mixin class $CheckInResultCopyWith<$Res>  {
  factory $CheckInResultCopyWith(CheckInResult value, $Res Function(CheckInResult) _then) = _$CheckInResultCopyWithImpl;
@useResult
$Res call({
 bool ok, CheckInRefusal? reason, CheckInBanner? banner, CheckInMemberSummary? member, CheckInBranchSummary? branch, int duePaisa
});


$CheckInMemberSummaryCopyWith<$Res>? get member;$CheckInBranchSummaryCopyWith<$Res>? get branch;

}
/// @nodoc
class _$CheckInResultCopyWithImpl<$Res>
    implements $CheckInResultCopyWith<$Res> {
  _$CheckInResultCopyWithImpl(this._self, this._then);

  final CheckInResult _self;
  final $Res Function(CheckInResult) _then;

/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? reason = freezed,Object? banner = freezed,Object? member = freezed,Object? branch = freezed,Object? duePaisa = null,}) {
  return _then(_self.copyWith(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as CheckInRefusal?,banner: freezed == banner ? _self.banner : banner // ignore: cast_nullable_to_non_nullable
as CheckInBanner?,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as CheckInMemberSummary?,branch: freezed == branch ? _self.branch : branch // ignore: cast_nullable_to_non_nullable
as CheckInBranchSummary?,duePaisa: null == duePaisa ? _self.duePaisa : duePaisa // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInMemberSummaryCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $CheckInMemberSummaryCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInBranchSummaryCopyWith<$Res>? get branch {
    if (_self.branch == null) {
    return null;
  }

  return $CheckInBranchSummaryCopyWith<$Res>(_self.branch!, (value) {
    return _then(_self.copyWith(branch: value));
  });
}
}


/// Adds pattern-matching-related methods to [CheckInResult].
extension CheckInResultPatterns on CheckInResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CheckInResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CheckInResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CheckInResult value)  $default,){
final _that = this;
switch (_that) {
case _CheckInResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CheckInResult value)?  $default,){
final _that = this;
switch (_that) {
case _CheckInResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool ok,  CheckInRefusal? reason,  CheckInBanner? banner,  CheckInMemberSummary? member,  CheckInBranchSummary? branch,  int duePaisa)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CheckInResult() when $default != null:
return $default(_that.ok,_that.reason,_that.banner,_that.member,_that.branch,_that.duePaisa);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool ok,  CheckInRefusal? reason,  CheckInBanner? banner,  CheckInMemberSummary? member,  CheckInBranchSummary? branch,  int duePaisa)  $default,) {final _that = this;
switch (_that) {
case _CheckInResult():
return $default(_that.ok,_that.reason,_that.banner,_that.member,_that.branch,_that.duePaisa);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool ok,  CheckInRefusal? reason,  CheckInBanner? banner,  CheckInMemberSummary? member,  CheckInBranchSummary? branch,  int duePaisa)?  $default,) {final _that = this;
switch (_that) {
case _CheckInResult() when $default != null:
return $default(_that.ok,_that.reason,_that.banner,_that.member,_that.branch,_that.duePaisa);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CheckInResult extends CheckInResult {
  const _CheckInResult({required this.ok, this.reason, this.banner, this.member, this.branch, this.duePaisa = 0}): super._();
  factory _CheckInResult.fromJson(Map<String, dynamic> json) => _$CheckInResultFromJson(json);

@override final  bool ok;
@override final  CheckInRefusal? reason;
@override final  CheckInBanner? banner;
@override final  CheckInMemberSummary? member;
@override final  CheckInBranchSummary? branch;
// Money is integer paisa end to end.
@override@JsonKey() final  int duePaisa;

/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckInResultCopyWith<_CheckInResult> get copyWith => __$CheckInResultCopyWithImpl<_CheckInResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckInResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckInResult&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.banner, banner) || other.banner == banner)&&(identical(other.member, member) || other.member == member)&&(identical(other.branch, branch) || other.branch == branch)&&(identical(other.duePaisa, duePaisa) || other.duePaisa == duePaisa));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,reason,banner,member,branch,duePaisa);

@override
String toString() {
  return 'CheckInResult(ok: $ok, reason: $reason, banner: $banner, member: $member, branch: $branch, duePaisa: $duePaisa)';
}


}

/// @nodoc
abstract mixin class _$CheckInResultCopyWith<$Res> implements $CheckInResultCopyWith<$Res> {
  factory _$CheckInResultCopyWith(_CheckInResult value, $Res Function(_CheckInResult) _then) = __$CheckInResultCopyWithImpl;
@override @useResult
$Res call({
 bool ok, CheckInRefusal? reason, CheckInBanner? banner, CheckInMemberSummary? member, CheckInBranchSummary? branch, int duePaisa
});


@override $CheckInMemberSummaryCopyWith<$Res>? get member;@override $CheckInBranchSummaryCopyWith<$Res>? get branch;

}
/// @nodoc
class __$CheckInResultCopyWithImpl<$Res>
    implements _$CheckInResultCopyWith<$Res> {
  __$CheckInResultCopyWithImpl(this._self, this._then);

  final _CheckInResult _self;
  final $Res Function(_CheckInResult) _then;

/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ok = null,Object? reason = freezed,Object? banner = freezed,Object? member = freezed,Object? branch = freezed,Object? duePaisa = null,}) {
  return _then(_CheckInResult(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as CheckInRefusal?,banner: freezed == banner ? _self.banner : banner // ignore: cast_nullable_to_non_nullable
as CheckInBanner?,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as CheckInMemberSummary?,branch: freezed == branch ? _self.branch : branch // ignore: cast_nullable_to_non_nullable
as CheckInBranchSummary?,duePaisa: null == duePaisa ? _self.duePaisa : duePaisa // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInMemberSummaryCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $CheckInMemberSummaryCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of CheckInResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInBranchSummaryCopyWith<$Res>? get branch {
    if (_self.branch == null) {
    return null;
  }

  return $CheckInBranchSummaryCopyWith<$Res>(_self.branch!, (value) {
    return _then(_self.copyWith(branch: value));
  });
}
}


/// @nodoc
mixin _$QrVerifyResult {

 bool get valid; QrRefusal? get reason; String? get memberId; String? get orgId; String? get memberCode; String? get fullName; String? get homeBranchId; DateTime? get expiresAt;
/// Create a copy of QrVerifyResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QrVerifyResultCopyWith<QrVerifyResult> get copyWith => _$QrVerifyResultCopyWithImpl<QrVerifyResult>(this as QrVerifyResult, _$identity);

  /// Serializes this QrVerifyResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QrVerifyResult&&(identical(other.valid, valid) || other.valid == valid)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,valid,reason,memberId,orgId,memberCode,fullName,homeBranchId,expiresAt);

@override
String toString() {
  return 'QrVerifyResult(valid: $valid, reason: $reason, memberId: $memberId, orgId: $orgId, memberCode: $memberCode, fullName: $fullName, homeBranchId: $homeBranchId, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $QrVerifyResultCopyWith<$Res>  {
  factory $QrVerifyResultCopyWith(QrVerifyResult value, $Res Function(QrVerifyResult) _then) = _$QrVerifyResultCopyWithImpl;
@useResult
$Res call({
 bool valid, QrRefusal? reason, String? memberId, String? orgId, String? memberCode, String? fullName, String? homeBranchId, DateTime? expiresAt
});




}
/// @nodoc
class _$QrVerifyResultCopyWithImpl<$Res>
    implements $QrVerifyResultCopyWith<$Res> {
  _$QrVerifyResultCopyWithImpl(this._self, this._then);

  final QrVerifyResult _self;
  final $Res Function(QrVerifyResult) _then;

/// Create a copy of QrVerifyResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? valid = null,Object? reason = freezed,Object? memberId = freezed,Object? orgId = freezed,Object? memberCode = freezed,Object? fullName = freezed,Object? homeBranchId = freezed,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
valid: null == valid ? _self.valid : valid // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as QrRefusal?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,orgId: freezed == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String?,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,homeBranchId: freezed == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [QrVerifyResult].
extension QrVerifyResultPatterns on QrVerifyResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QrVerifyResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QrVerifyResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QrVerifyResult value)  $default,){
final _that = this;
switch (_that) {
case _QrVerifyResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QrVerifyResult value)?  $default,){
final _that = this;
switch (_that) {
case _QrVerifyResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool valid,  QrRefusal? reason,  String? memberId,  String? orgId,  String? memberCode,  String? fullName,  String? homeBranchId,  DateTime? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QrVerifyResult() when $default != null:
return $default(_that.valid,_that.reason,_that.memberId,_that.orgId,_that.memberCode,_that.fullName,_that.homeBranchId,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool valid,  QrRefusal? reason,  String? memberId,  String? orgId,  String? memberCode,  String? fullName,  String? homeBranchId,  DateTime? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _QrVerifyResult():
return $default(_that.valid,_that.reason,_that.memberId,_that.orgId,_that.memberCode,_that.fullName,_that.homeBranchId,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool valid,  QrRefusal? reason,  String? memberId,  String? orgId,  String? memberCode,  String? fullName,  String? homeBranchId,  DateTime? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _QrVerifyResult() when $default != null:
return $default(_that.valid,_that.reason,_that.memberId,_that.orgId,_that.memberCode,_that.fullName,_that.homeBranchId,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _QrVerifyResult extends QrVerifyResult {
  const _QrVerifyResult({required this.valid, this.reason, this.memberId, this.orgId, this.memberCode, this.fullName, this.homeBranchId, this.expiresAt}): super._();
  factory _QrVerifyResult.fromJson(Map<String, dynamic> json) => _$QrVerifyResultFromJson(json);

@override final  bool valid;
@override final  QrRefusal? reason;
@override final  String? memberId;
@override final  String? orgId;
@override final  String? memberCode;
@override final  String? fullName;
@override final  String? homeBranchId;
@override final  DateTime? expiresAt;

/// Create a copy of QrVerifyResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QrVerifyResultCopyWith<_QrVerifyResult> get copyWith => __$QrVerifyResultCopyWithImpl<_QrVerifyResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QrVerifyResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _QrVerifyResult&&(identical(other.valid, valid) || other.valid == valid)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,valid,reason,memberId,orgId,memberCode,fullName,homeBranchId,expiresAt);

@override
String toString() {
  return 'QrVerifyResult(valid: $valid, reason: $reason, memberId: $memberId, orgId: $orgId, memberCode: $memberCode, fullName: $fullName, homeBranchId: $homeBranchId, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$QrVerifyResultCopyWith<$Res> implements $QrVerifyResultCopyWith<$Res> {
  factory _$QrVerifyResultCopyWith(_QrVerifyResult value, $Res Function(_QrVerifyResult) _then) = __$QrVerifyResultCopyWithImpl;
@override @useResult
$Res call({
 bool valid, QrRefusal? reason, String? memberId, String? orgId, String? memberCode, String? fullName, String? homeBranchId, DateTime? expiresAt
});




}
/// @nodoc
class __$QrVerifyResultCopyWithImpl<$Res>
    implements _$QrVerifyResultCopyWith<$Res> {
  __$QrVerifyResultCopyWithImpl(this._self, this._then);

  final _QrVerifyResult _self;
  final $Res Function(_QrVerifyResult) _then;

/// Create a copy of QrVerifyResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? valid = null,Object? reason = freezed,Object? memberId = freezed,Object? orgId = freezed,Object? memberCode = freezed,Object? fullName = freezed,Object? homeBranchId = freezed,Object? expiresAt = freezed,}) {
  return _then(_QrVerifyResult(
valid: null == valid ? _self.valid : valid // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as QrRefusal?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,orgId: freezed == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String?,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,homeBranchId: freezed == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$CheckOutResult {

 bool get ok;// Plain text rather than an enum: the console only ever asks `ok`, and a
// reason this build does not know must not turn a recorded check-out into
// an error.
 String? get reason; String? get attendanceId; DateTime? get checkedInAt; DateTime? get checkedOutAt;
/// Create a copy of CheckOutResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckOutResultCopyWith<CheckOutResult> get copyWith => _$CheckOutResultCopyWithImpl<CheckOutResult>(this as CheckOutResult, _$identity);

  /// Serializes this CheckOutResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckOutResult&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.attendanceId, attendanceId) || other.attendanceId == attendanceId)&&(identical(other.checkedInAt, checkedInAt) || other.checkedInAt == checkedInAt)&&(identical(other.checkedOutAt, checkedOutAt) || other.checkedOutAt == checkedOutAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,reason,attendanceId,checkedInAt,checkedOutAt);

@override
String toString() {
  return 'CheckOutResult(ok: $ok, reason: $reason, attendanceId: $attendanceId, checkedInAt: $checkedInAt, checkedOutAt: $checkedOutAt)';
}


}

/// @nodoc
abstract mixin class $CheckOutResultCopyWith<$Res>  {
  factory $CheckOutResultCopyWith(CheckOutResult value, $Res Function(CheckOutResult) _then) = _$CheckOutResultCopyWithImpl;
@useResult
$Res call({
 bool ok, String? reason, String? attendanceId, DateTime? checkedInAt, DateTime? checkedOutAt
});




}
/// @nodoc
class _$CheckOutResultCopyWithImpl<$Res>
    implements $CheckOutResultCopyWith<$Res> {
  _$CheckOutResultCopyWithImpl(this._self, this._then);

  final CheckOutResult _self;
  final $Res Function(CheckOutResult) _then;

/// Create a copy of CheckOutResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? reason = freezed,Object? attendanceId = freezed,Object? checkedInAt = freezed,Object? checkedOutAt = freezed,}) {
  return _then(_self.copyWith(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,attendanceId: freezed == attendanceId ? _self.attendanceId : attendanceId // ignore: cast_nullable_to_non_nullable
as String?,checkedInAt: freezed == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,checkedOutAt: freezed == checkedOutAt ? _self.checkedOutAt : checkedOutAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CheckOutResult].
extension CheckOutResultPatterns on CheckOutResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CheckOutResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CheckOutResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CheckOutResult value)  $default,){
final _that = this;
switch (_that) {
case _CheckOutResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CheckOutResult value)?  $default,){
final _that = this;
switch (_that) {
case _CheckOutResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool ok,  String? reason,  String? attendanceId,  DateTime? checkedInAt,  DateTime? checkedOutAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CheckOutResult() when $default != null:
return $default(_that.ok,_that.reason,_that.attendanceId,_that.checkedInAt,_that.checkedOutAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool ok,  String? reason,  String? attendanceId,  DateTime? checkedInAt,  DateTime? checkedOutAt)  $default,) {final _that = this;
switch (_that) {
case _CheckOutResult():
return $default(_that.ok,_that.reason,_that.attendanceId,_that.checkedInAt,_that.checkedOutAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool ok,  String? reason,  String? attendanceId,  DateTime? checkedInAt,  DateTime? checkedOutAt)?  $default,) {final _that = this;
switch (_that) {
case _CheckOutResult() when $default != null:
return $default(_that.ok,_that.reason,_that.attendanceId,_that.checkedInAt,_that.checkedOutAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CheckOutResult implements CheckOutResult {
  const _CheckOutResult({required this.ok, this.reason, this.attendanceId, this.checkedInAt, this.checkedOutAt});
  factory _CheckOutResult.fromJson(Map<String, dynamic> json) => _$CheckOutResultFromJson(json);

@override final  bool ok;
// Plain text rather than an enum: the console only ever asks `ok`, and a
// reason this build does not know must not turn a recorded check-out into
// an error.
@override final  String? reason;
@override final  String? attendanceId;
@override final  DateTime? checkedInAt;
@override final  DateTime? checkedOutAt;

/// Create a copy of CheckOutResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckOutResultCopyWith<_CheckOutResult> get copyWith => __$CheckOutResultCopyWithImpl<_CheckOutResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckOutResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckOutResult&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.attendanceId, attendanceId) || other.attendanceId == attendanceId)&&(identical(other.checkedInAt, checkedInAt) || other.checkedInAt == checkedInAt)&&(identical(other.checkedOutAt, checkedOutAt) || other.checkedOutAt == checkedOutAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,reason,attendanceId,checkedInAt,checkedOutAt);

@override
String toString() {
  return 'CheckOutResult(ok: $ok, reason: $reason, attendanceId: $attendanceId, checkedInAt: $checkedInAt, checkedOutAt: $checkedOutAt)';
}


}

/// @nodoc
abstract mixin class _$CheckOutResultCopyWith<$Res> implements $CheckOutResultCopyWith<$Res> {
  factory _$CheckOutResultCopyWith(_CheckOutResult value, $Res Function(_CheckOutResult) _then) = __$CheckOutResultCopyWithImpl;
@override @useResult
$Res call({
 bool ok, String? reason, String? attendanceId, DateTime? checkedInAt, DateTime? checkedOutAt
});




}
/// @nodoc
class __$CheckOutResultCopyWithImpl<$Res>
    implements _$CheckOutResultCopyWith<$Res> {
  __$CheckOutResultCopyWithImpl(this._self, this._then);

  final _CheckOutResult _self;
  final $Res Function(_CheckOutResult) _then;

/// Create a copy of CheckOutResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ok = null,Object? reason = freezed,Object? attendanceId = freezed,Object? checkedInAt = freezed,Object? checkedOutAt = freezed,}) {
  return _then(_CheckOutResult(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,attendanceId: freezed == attendanceId ? _self.attendanceId : attendanceId // ignore: cast_nullable_to_non_nullable
as String?,checkedInAt: freezed == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,checkedOutAt: freezed == checkedOutAt ? _self.checkedOutAt : checkedOutAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
