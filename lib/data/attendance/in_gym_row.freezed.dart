// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'in_gym_row.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InGymRow {

// The visit, which is what `check_out_member` closes.
 String get attendanceId; String get memberId; String get fullName; DateTime get checkedInAt;// Whole minutes since check-in, as the database counted them when it
// answered. Stale by however long the roster has been on screen.
 int get minutesIn; String? get memberCode; String? get phone; String? get photoPath; String? get branchId; String? get branchName; MembershipStatus? get membershipStatus; int? get daysToExpiry;// Money is integer paisa end to end.
 int get duePaisa;
/// Create a copy of InGymRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InGymRowCopyWith<InGymRow> get copyWith => _$InGymRowCopyWithImpl<InGymRow>(this as InGymRow, _$identity);

  /// Serializes this InGymRow to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InGymRow&&(identical(other.attendanceId, attendanceId) || other.attendanceId == attendanceId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.checkedInAt, checkedInAt) || other.checkedInAt == checkedInAt)&&(identical(other.minutesIn, minutesIn) || other.minutesIn == minutesIn)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.photoPath, photoPath) || other.photoPath == photoPath)&&(identical(other.branchId, branchId) || other.branchId == branchId)&&(identical(other.branchName, branchName) || other.branchName == branchName)&&(identical(other.membershipStatus, membershipStatus) || other.membershipStatus == membershipStatus)&&(identical(other.daysToExpiry, daysToExpiry) || other.daysToExpiry == daysToExpiry)&&(identical(other.duePaisa, duePaisa) || other.duePaisa == duePaisa));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,attendanceId,memberId,fullName,checkedInAt,minutesIn,memberCode,phone,photoPath,branchId,branchName,membershipStatus,daysToExpiry,duePaisa);

@override
String toString() {
  return 'InGymRow(attendanceId: $attendanceId, memberId: $memberId, fullName: $fullName, checkedInAt: $checkedInAt, minutesIn: $minutesIn, memberCode: $memberCode, phone: $phone, photoPath: $photoPath, branchId: $branchId, branchName: $branchName, membershipStatus: $membershipStatus, daysToExpiry: $daysToExpiry, duePaisa: $duePaisa)';
}


}

/// @nodoc
abstract mixin class $InGymRowCopyWith<$Res>  {
  factory $InGymRowCopyWith(InGymRow value, $Res Function(InGymRow) _then) = _$InGymRowCopyWithImpl;
@useResult
$Res call({
 String attendanceId, String memberId, String fullName, DateTime checkedInAt, int minutesIn, String? memberCode, String? phone, String? photoPath, String? branchId, String? branchName, MembershipStatus? membershipStatus, int? daysToExpiry, int duePaisa
});




}
/// @nodoc
class _$InGymRowCopyWithImpl<$Res>
    implements $InGymRowCopyWith<$Res> {
  _$InGymRowCopyWithImpl(this._self, this._then);

  final InGymRow _self;
  final $Res Function(InGymRow) _then;

/// Create a copy of InGymRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? attendanceId = null,Object? memberId = null,Object? fullName = null,Object? checkedInAt = null,Object? minutesIn = null,Object? memberCode = freezed,Object? phone = freezed,Object? photoPath = freezed,Object? branchId = freezed,Object? branchName = freezed,Object? membershipStatus = freezed,Object? daysToExpiry = freezed,Object? duePaisa = null,}) {
  return _then(_self.copyWith(
attendanceId: null == attendanceId ? _self.attendanceId : attendanceId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,checkedInAt: null == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime,minutesIn: null == minutesIn ? _self.minutesIn : minutesIn // ignore: cast_nullable_to_non_nullable
as int,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,photoPath: freezed == photoPath ? _self.photoPath : photoPath // ignore: cast_nullable_to_non_nullable
as String?,branchId: freezed == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String?,branchName: freezed == branchName ? _self.branchName : branchName // ignore: cast_nullable_to_non_nullable
as String?,membershipStatus: freezed == membershipStatus ? _self.membershipStatus : membershipStatus // ignore: cast_nullable_to_non_nullable
as MembershipStatus?,daysToExpiry: freezed == daysToExpiry ? _self.daysToExpiry : daysToExpiry // ignore: cast_nullable_to_non_nullable
as int?,duePaisa: null == duePaisa ? _self.duePaisa : duePaisa // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [InGymRow].
extension InGymRowPatterns on InGymRow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InGymRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InGymRow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InGymRow value)  $default,){
final _that = this;
switch (_that) {
case _InGymRow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InGymRow value)?  $default,){
final _that = this;
switch (_that) {
case _InGymRow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String attendanceId,  String memberId,  String fullName,  DateTime checkedInAt,  int minutesIn,  String? memberCode,  String? phone,  String? photoPath,  String? branchId,  String? branchName,  MembershipStatus? membershipStatus,  int? daysToExpiry,  int duePaisa)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InGymRow() when $default != null:
return $default(_that.attendanceId,_that.memberId,_that.fullName,_that.checkedInAt,_that.minutesIn,_that.memberCode,_that.phone,_that.photoPath,_that.branchId,_that.branchName,_that.membershipStatus,_that.daysToExpiry,_that.duePaisa);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String attendanceId,  String memberId,  String fullName,  DateTime checkedInAt,  int minutesIn,  String? memberCode,  String? phone,  String? photoPath,  String? branchId,  String? branchName,  MembershipStatus? membershipStatus,  int? daysToExpiry,  int duePaisa)  $default,) {final _that = this;
switch (_that) {
case _InGymRow():
return $default(_that.attendanceId,_that.memberId,_that.fullName,_that.checkedInAt,_that.minutesIn,_that.memberCode,_that.phone,_that.photoPath,_that.branchId,_that.branchName,_that.membershipStatus,_that.daysToExpiry,_that.duePaisa);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String attendanceId,  String memberId,  String fullName,  DateTime checkedInAt,  int minutesIn,  String? memberCode,  String? phone,  String? photoPath,  String? branchId,  String? branchName,  MembershipStatus? membershipStatus,  int? daysToExpiry,  int duePaisa)?  $default,) {final _that = this;
switch (_that) {
case _InGymRow() when $default != null:
return $default(_that.attendanceId,_that.memberId,_that.fullName,_that.checkedInAt,_that.minutesIn,_that.memberCode,_that.phone,_that.photoPath,_that.branchId,_that.branchName,_that.membershipStatus,_that.daysToExpiry,_that.duePaisa);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _InGymRow implements InGymRow {
  const _InGymRow({required this.attendanceId, required this.memberId, required this.fullName, required this.checkedInAt, required this.minutesIn, this.memberCode, this.phone, this.photoPath, this.branchId, this.branchName, this.membershipStatus, this.daysToExpiry, this.duePaisa = 0});
  factory _InGymRow.fromJson(Map<String, dynamic> json) => _$InGymRowFromJson(json);

// The visit, which is what `check_out_member` closes.
@override final  String attendanceId;
@override final  String memberId;
@override final  String fullName;
@override final  DateTime checkedInAt;
// Whole minutes since check-in, as the database counted them when it
// answered. Stale by however long the roster has been on screen.
@override final  int minutesIn;
@override final  String? memberCode;
@override final  String? phone;
@override final  String? photoPath;
@override final  String? branchId;
@override final  String? branchName;
@override final  MembershipStatus? membershipStatus;
@override final  int? daysToExpiry;
// Money is integer paisa end to end.
@override@JsonKey() final  int duePaisa;

/// Create a copy of InGymRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InGymRowCopyWith<_InGymRow> get copyWith => __$InGymRowCopyWithImpl<_InGymRow>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InGymRowToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InGymRow&&(identical(other.attendanceId, attendanceId) || other.attendanceId == attendanceId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.checkedInAt, checkedInAt) || other.checkedInAt == checkedInAt)&&(identical(other.minutesIn, minutesIn) || other.minutesIn == minutesIn)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.photoPath, photoPath) || other.photoPath == photoPath)&&(identical(other.branchId, branchId) || other.branchId == branchId)&&(identical(other.branchName, branchName) || other.branchName == branchName)&&(identical(other.membershipStatus, membershipStatus) || other.membershipStatus == membershipStatus)&&(identical(other.daysToExpiry, daysToExpiry) || other.daysToExpiry == daysToExpiry)&&(identical(other.duePaisa, duePaisa) || other.duePaisa == duePaisa));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,attendanceId,memberId,fullName,checkedInAt,minutesIn,memberCode,phone,photoPath,branchId,branchName,membershipStatus,daysToExpiry,duePaisa);

@override
String toString() {
  return 'InGymRow(attendanceId: $attendanceId, memberId: $memberId, fullName: $fullName, checkedInAt: $checkedInAt, minutesIn: $minutesIn, memberCode: $memberCode, phone: $phone, photoPath: $photoPath, branchId: $branchId, branchName: $branchName, membershipStatus: $membershipStatus, daysToExpiry: $daysToExpiry, duePaisa: $duePaisa)';
}


}

/// @nodoc
abstract mixin class _$InGymRowCopyWith<$Res> implements $InGymRowCopyWith<$Res> {
  factory _$InGymRowCopyWith(_InGymRow value, $Res Function(_InGymRow) _then) = __$InGymRowCopyWithImpl;
@override @useResult
$Res call({
 String attendanceId, String memberId, String fullName, DateTime checkedInAt, int minutesIn, String? memberCode, String? phone, String? photoPath, String? branchId, String? branchName, MembershipStatus? membershipStatus, int? daysToExpiry, int duePaisa
});




}
/// @nodoc
class __$InGymRowCopyWithImpl<$Res>
    implements _$InGymRowCopyWith<$Res> {
  __$InGymRowCopyWithImpl(this._self, this._then);

  final _InGymRow _self;
  final $Res Function(_InGymRow) _then;

/// Create a copy of InGymRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? attendanceId = null,Object? memberId = null,Object? fullName = null,Object? checkedInAt = null,Object? minutesIn = null,Object? memberCode = freezed,Object? phone = freezed,Object? photoPath = freezed,Object? branchId = freezed,Object? branchName = freezed,Object? membershipStatus = freezed,Object? daysToExpiry = freezed,Object? duePaisa = null,}) {
  return _then(_InGymRow(
attendanceId: null == attendanceId ? _self.attendanceId : attendanceId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,checkedInAt: null == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime,minutesIn: null == minutesIn ? _self.minutesIn : minutesIn // ignore: cast_nullable_to_non_nullable
as int,memberCode: freezed == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,photoPath: freezed == photoPath ? _self.photoPath : photoPath // ignore: cast_nullable_to_non_nullable
as String?,branchId: freezed == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String?,branchName: freezed == branchName ? _self.branchName : branchName // ignore: cast_nullable_to_non_nullable
as String?,membershipStatus: freezed == membershipStatus ? _self.membershipStatus : membershipStatus // ignore: cast_nullable_to_non_nullable
as MembershipStatus?,daysToExpiry: freezed == daysToExpiry ? _self.daysToExpiry : daysToExpiry // ignore: cast_nullable_to_non_nullable
as int?,duePaisa: null == duePaisa ? _self.duePaisa : duePaisa // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
