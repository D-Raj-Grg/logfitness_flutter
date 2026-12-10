// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'staff_attendance.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StaffAttendanceSummary {

 DateTime? get lastClockInAt;@NullablePlainDateConverter() DateTime? get lastAttendedOn; bool get onShift; int get lifetimeDays; int get daysInRange; int get minutesInRange; int get openShiftsInRange;/// Shifts in the window closed without a clock-out; their time is not in
/// [minutesInRange].
 int get forgottenShiftsInRange;
/// Create a copy of StaffAttendanceSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StaffAttendanceSummaryCopyWith<StaffAttendanceSummary> get copyWith => _$StaffAttendanceSummaryCopyWithImpl<StaffAttendanceSummary>(this as StaffAttendanceSummary, _$identity);

  /// Serializes this StaffAttendanceSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StaffAttendanceSummary&&(identical(other.lastClockInAt, lastClockInAt) || other.lastClockInAt == lastClockInAt)&&(identical(other.lastAttendedOn, lastAttendedOn) || other.lastAttendedOn == lastAttendedOn)&&(identical(other.onShift, onShift) || other.onShift == onShift)&&(identical(other.lifetimeDays, lifetimeDays) || other.lifetimeDays == lifetimeDays)&&(identical(other.daysInRange, daysInRange) || other.daysInRange == daysInRange)&&(identical(other.minutesInRange, minutesInRange) || other.minutesInRange == minutesInRange)&&(identical(other.openShiftsInRange, openShiftsInRange) || other.openShiftsInRange == openShiftsInRange)&&(identical(other.forgottenShiftsInRange, forgottenShiftsInRange) || other.forgottenShiftsInRange == forgottenShiftsInRange));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,lastClockInAt,lastAttendedOn,onShift,lifetimeDays,daysInRange,minutesInRange,openShiftsInRange,forgottenShiftsInRange);

@override
String toString() {
  return 'StaffAttendanceSummary(lastClockInAt: $lastClockInAt, lastAttendedOn: $lastAttendedOn, onShift: $onShift, lifetimeDays: $lifetimeDays, daysInRange: $daysInRange, minutesInRange: $minutesInRange, openShiftsInRange: $openShiftsInRange, forgottenShiftsInRange: $forgottenShiftsInRange)';
}


}

/// @nodoc
abstract mixin class $StaffAttendanceSummaryCopyWith<$Res>  {
  factory $StaffAttendanceSummaryCopyWith(StaffAttendanceSummary value, $Res Function(StaffAttendanceSummary) _then) = _$StaffAttendanceSummaryCopyWithImpl;
@useResult
$Res call({
 DateTime? lastClockInAt,@NullablePlainDateConverter() DateTime? lastAttendedOn, bool onShift, int lifetimeDays, int daysInRange, int minutesInRange, int openShiftsInRange, int forgottenShiftsInRange
});




}
/// @nodoc
class _$StaffAttendanceSummaryCopyWithImpl<$Res>
    implements $StaffAttendanceSummaryCopyWith<$Res> {
  _$StaffAttendanceSummaryCopyWithImpl(this._self, this._then);

  final StaffAttendanceSummary _self;
  final $Res Function(StaffAttendanceSummary) _then;

/// Create a copy of StaffAttendanceSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lastClockInAt = freezed,Object? lastAttendedOn = freezed,Object? onShift = null,Object? lifetimeDays = null,Object? daysInRange = null,Object? minutesInRange = null,Object? openShiftsInRange = null,Object? forgottenShiftsInRange = null,}) {
  return _then(_self.copyWith(
lastClockInAt: freezed == lastClockInAt ? _self.lastClockInAt : lastClockInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastAttendedOn: freezed == lastAttendedOn ? _self.lastAttendedOn : lastAttendedOn // ignore: cast_nullable_to_non_nullable
as DateTime?,onShift: null == onShift ? _self.onShift : onShift // ignore: cast_nullable_to_non_nullable
as bool,lifetimeDays: null == lifetimeDays ? _self.lifetimeDays : lifetimeDays // ignore: cast_nullable_to_non_nullable
as int,daysInRange: null == daysInRange ? _self.daysInRange : daysInRange // ignore: cast_nullable_to_non_nullable
as int,minutesInRange: null == minutesInRange ? _self.minutesInRange : minutesInRange // ignore: cast_nullable_to_non_nullable
as int,openShiftsInRange: null == openShiftsInRange ? _self.openShiftsInRange : openShiftsInRange // ignore: cast_nullable_to_non_nullable
as int,forgottenShiftsInRange: null == forgottenShiftsInRange ? _self.forgottenShiftsInRange : forgottenShiftsInRange // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [StaffAttendanceSummary].
extension StaffAttendanceSummaryPatterns on StaffAttendanceSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StaffAttendanceSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StaffAttendanceSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StaffAttendanceSummary value)  $default,){
final _that = this;
switch (_that) {
case _StaffAttendanceSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StaffAttendanceSummary value)?  $default,){
final _that = this;
switch (_that) {
case _StaffAttendanceSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime? lastClockInAt, @NullablePlainDateConverter()  DateTime? lastAttendedOn,  bool onShift,  int lifetimeDays,  int daysInRange,  int minutesInRange,  int openShiftsInRange,  int forgottenShiftsInRange)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StaffAttendanceSummary() when $default != null:
return $default(_that.lastClockInAt,_that.lastAttendedOn,_that.onShift,_that.lifetimeDays,_that.daysInRange,_that.minutesInRange,_that.openShiftsInRange,_that.forgottenShiftsInRange);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime? lastClockInAt, @NullablePlainDateConverter()  DateTime? lastAttendedOn,  bool onShift,  int lifetimeDays,  int daysInRange,  int minutesInRange,  int openShiftsInRange,  int forgottenShiftsInRange)  $default,) {final _that = this;
switch (_that) {
case _StaffAttendanceSummary():
return $default(_that.lastClockInAt,_that.lastAttendedOn,_that.onShift,_that.lifetimeDays,_that.daysInRange,_that.minutesInRange,_that.openShiftsInRange,_that.forgottenShiftsInRange);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime? lastClockInAt, @NullablePlainDateConverter()  DateTime? lastAttendedOn,  bool onShift,  int lifetimeDays,  int daysInRange,  int minutesInRange,  int openShiftsInRange,  int forgottenShiftsInRange)?  $default,) {final _that = this;
switch (_that) {
case _StaffAttendanceSummary() when $default != null:
return $default(_that.lastClockInAt,_that.lastAttendedOn,_that.onShift,_that.lifetimeDays,_that.daysInRange,_that.minutesInRange,_that.openShiftsInRange,_that.forgottenShiftsInRange);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _StaffAttendanceSummary implements StaffAttendanceSummary {
  const _StaffAttendanceSummary({this.lastClockInAt, @NullablePlainDateConverter() this.lastAttendedOn, this.onShift = false, this.lifetimeDays = 0, this.daysInRange = 0, this.minutesInRange = 0, this.openShiftsInRange = 0, this.forgottenShiftsInRange = 0});
  factory _StaffAttendanceSummary.fromJson(Map<String, dynamic> json) => _$StaffAttendanceSummaryFromJson(json);

@override final  DateTime? lastClockInAt;
@override@NullablePlainDateConverter() final  DateTime? lastAttendedOn;
@override@JsonKey() final  bool onShift;
@override@JsonKey() final  int lifetimeDays;
@override@JsonKey() final  int daysInRange;
@override@JsonKey() final  int minutesInRange;
@override@JsonKey() final  int openShiftsInRange;
/// Shifts in the window closed without a clock-out; their time is not in
/// [minutesInRange].
@override@JsonKey() final  int forgottenShiftsInRange;

/// Create a copy of StaffAttendanceSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StaffAttendanceSummaryCopyWith<_StaffAttendanceSummary> get copyWith => __$StaffAttendanceSummaryCopyWithImpl<_StaffAttendanceSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StaffAttendanceSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StaffAttendanceSummary&&(identical(other.lastClockInAt, lastClockInAt) || other.lastClockInAt == lastClockInAt)&&(identical(other.lastAttendedOn, lastAttendedOn) || other.lastAttendedOn == lastAttendedOn)&&(identical(other.onShift, onShift) || other.onShift == onShift)&&(identical(other.lifetimeDays, lifetimeDays) || other.lifetimeDays == lifetimeDays)&&(identical(other.daysInRange, daysInRange) || other.daysInRange == daysInRange)&&(identical(other.minutesInRange, minutesInRange) || other.minutesInRange == minutesInRange)&&(identical(other.openShiftsInRange, openShiftsInRange) || other.openShiftsInRange == openShiftsInRange)&&(identical(other.forgottenShiftsInRange, forgottenShiftsInRange) || other.forgottenShiftsInRange == forgottenShiftsInRange));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,lastClockInAt,lastAttendedOn,onShift,lifetimeDays,daysInRange,minutesInRange,openShiftsInRange,forgottenShiftsInRange);

@override
String toString() {
  return 'StaffAttendanceSummary(lastClockInAt: $lastClockInAt, lastAttendedOn: $lastAttendedOn, onShift: $onShift, lifetimeDays: $lifetimeDays, daysInRange: $daysInRange, minutesInRange: $minutesInRange, openShiftsInRange: $openShiftsInRange, forgottenShiftsInRange: $forgottenShiftsInRange)';
}


}

/// @nodoc
abstract mixin class _$StaffAttendanceSummaryCopyWith<$Res> implements $StaffAttendanceSummaryCopyWith<$Res> {
  factory _$StaffAttendanceSummaryCopyWith(_StaffAttendanceSummary value, $Res Function(_StaffAttendanceSummary) _then) = __$StaffAttendanceSummaryCopyWithImpl;
@override @useResult
$Res call({
 DateTime? lastClockInAt,@NullablePlainDateConverter() DateTime? lastAttendedOn, bool onShift, int lifetimeDays, int daysInRange, int minutesInRange, int openShiftsInRange, int forgottenShiftsInRange
});




}
/// @nodoc
class __$StaffAttendanceSummaryCopyWithImpl<$Res>
    implements _$StaffAttendanceSummaryCopyWith<$Res> {
  __$StaffAttendanceSummaryCopyWithImpl(this._self, this._then);

  final _StaffAttendanceSummary _self;
  final $Res Function(_StaffAttendanceSummary) _then;

/// Create a copy of StaffAttendanceSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lastClockInAt = freezed,Object? lastAttendedOn = freezed,Object? onShift = null,Object? lifetimeDays = null,Object? daysInRange = null,Object? minutesInRange = null,Object? openShiftsInRange = null,Object? forgottenShiftsInRange = null,}) {
  return _then(_StaffAttendanceSummary(
lastClockInAt: freezed == lastClockInAt ? _self.lastClockInAt : lastClockInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastAttendedOn: freezed == lastAttendedOn ? _self.lastAttendedOn : lastAttendedOn // ignore: cast_nullable_to_non_nullable
as DateTime?,onShift: null == onShift ? _self.onShift : onShift // ignore: cast_nullable_to_non_nullable
as bool,lifetimeDays: null == lifetimeDays ? _self.lifetimeDays : lifetimeDays // ignore: cast_nullable_to_non_nullable
as int,daysInRange: null == daysInRange ? _self.daysInRange : daysInRange // ignore: cast_nullable_to_non_nullable
as int,minutesInRange: null == minutesInRange ? _self.minutesInRange : minutesInRange // ignore: cast_nullable_to_non_nullable
as int,openShiftsInRange: null == openShiftsInRange ? _self.openShiftsInRange : openShiftsInRange // ignore: cast_nullable_to_non_nullable
as int,forgottenShiftsInRange: null == forgottenShiftsInRange ? _self.forgottenShiftsInRange : forgottenShiftsInRange // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$StaffShift {

 String get id; String get orgId; String get staffId; String? get staffName; String get branchId; String get branchName; String? get deviceId; String? get deviceName; DateTime get clockedInAt; DateTime? get clockedOutAt;@PlainDateConverter() DateTime get attendedOn;/// `card`, `offline_card` or `manual` (a check constraint, not an enum).
 String get inSource; String? get outSource; bool get autoClosed; String? get notes;
/// Create a copy of StaffShift
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StaffShiftCopyWith<StaffShift> get copyWith => _$StaffShiftCopyWithImpl<StaffShift>(this as StaffShift, _$identity);

  /// Serializes this StaffShift to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StaffShift&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.staffId, staffId) || other.staffId == staffId)&&(identical(other.staffName, staffName) || other.staffName == staffName)&&(identical(other.branchId, branchId) || other.branchId == branchId)&&(identical(other.branchName, branchName) || other.branchName == branchName)&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.deviceName, deviceName) || other.deviceName == deviceName)&&(identical(other.clockedInAt, clockedInAt) || other.clockedInAt == clockedInAt)&&(identical(other.clockedOutAt, clockedOutAt) || other.clockedOutAt == clockedOutAt)&&(identical(other.attendedOn, attendedOn) || other.attendedOn == attendedOn)&&(identical(other.inSource, inSource) || other.inSource == inSource)&&(identical(other.outSource, outSource) || other.outSource == outSource)&&(identical(other.autoClosed, autoClosed) || other.autoClosed == autoClosed)&&(identical(other.notes, notes) || other.notes == notes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,staffId,staffName,branchId,branchName,deviceId,deviceName,clockedInAt,clockedOutAt,attendedOn,inSource,outSource,autoClosed,notes);

@override
String toString() {
  return 'StaffShift(id: $id, orgId: $orgId, staffId: $staffId, staffName: $staffName, branchId: $branchId, branchName: $branchName, deviceId: $deviceId, deviceName: $deviceName, clockedInAt: $clockedInAt, clockedOutAt: $clockedOutAt, attendedOn: $attendedOn, inSource: $inSource, outSource: $outSource, autoClosed: $autoClosed, notes: $notes)';
}


}

/// @nodoc
abstract mixin class $StaffShiftCopyWith<$Res>  {
  factory $StaffShiftCopyWith(StaffShift value, $Res Function(StaffShift) _then) = _$StaffShiftCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, String staffId, String? staffName, String branchId, String branchName, String? deviceId, String? deviceName, DateTime clockedInAt, DateTime? clockedOutAt,@PlainDateConverter() DateTime attendedOn, String inSource, String? outSource, bool autoClosed, String? notes
});




}
/// @nodoc
class _$StaffShiftCopyWithImpl<$Res>
    implements $StaffShiftCopyWith<$Res> {
  _$StaffShiftCopyWithImpl(this._self, this._then);

  final StaffShift _self;
  final $Res Function(StaffShift) _then;

/// Create a copy of StaffShift
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? staffId = null,Object? staffName = freezed,Object? branchId = null,Object? branchName = null,Object? deviceId = freezed,Object? deviceName = freezed,Object? clockedInAt = null,Object? clockedOutAt = freezed,Object? attendedOn = null,Object? inSource = null,Object? outSource = freezed,Object? autoClosed = null,Object? notes = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,staffId: null == staffId ? _self.staffId : staffId // ignore: cast_nullable_to_non_nullable
as String,staffName: freezed == staffName ? _self.staffName : staffName // ignore: cast_nullable_to_non_nullable
as String?,branchId: null == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String,branchName: null == branchName ? _self.branchName : branchName // ignore: cast_nullable_to_non_nullable
as String,deviceId: freezed == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String?,deviceName: freezed == deviceName ? _self.deviceName : deviceName // ignore: cast_nullable_to_non_nullable
as String?,clockedInAt: null == clockedInAt ? _self.clockedInAt : clockedInAt // ignore: cast_nullable_to_non_nullable
as DateTime,clockedOutAt: freezed == clockedOutAt ? _self.clockedOutAt : clockedOutAt // ignore: cast_nullable_to_non_nullable
as DateTime?,attendedOn: null == attendedOn ? _self.attendedOn : attendedOn // ignore: cast_nullable_to_non_nullable
as DateTime,inSource: null == inSource ? _self.inSource : inSource // ignore: cast_nullable_to_non_nullable
as String,outSource: freezed == outSource ? _self.outSource : outSource // ignore: cast_nullable_to_non_nullable
as String?,autoClosed: null == autoClosed ? _self.autoClosed : autoClosed // ignore: cast_nullable_to_non_nullable
as bool,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StaffShift].
extension StaffShiftPatterns on StaffShift {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StaffShift value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StaffShift() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StaffShift value)  $default,){
final _that = this;
switch (_that) {
case _StaffShift():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StaffShift value)?  $default,){
final _that = this;
switch (_that) {
case _StaffShift() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  String staffId,  String? staffName,  String branchId,  String branchName,  String? deviceId,  String? deviceName,  DateTime clockedInAt,  DateTime? clockedOutAt, @PlainDateConverter()  DateTime attendedOn,  String inSource,  String? outSource,  bool autoClosed,  String? notes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StaffShift() when $default != null:
return $default(_that.id,_that.orgId,_that.staffId,_that.staffName,_that.branchId,_that.branchName,_that.deviceId,_that.deviceName,_that.clockedInAt,_that.clockedOutAt,_that.attendedOn,_that.inSource,_that.outSource,_that.autoClosed,_that.notes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  String staffId,  String? staffName,  String branchId,  String branchName,  String? deviceId,  String? deviceName,  DateTime clockedInAt,  DateTime? clockedOutAt, @PlainDateConverter()  DateTime attendedOn,  String inSource,  String? outSource,  bool autoClosed,  String? notes)  $default,) {final _that = this;
switch (_that) {
case _StaffShift():
return $default(_that.id,_that.orgId,_that.staffId,_that.staffName,_that.branchId,_that.branchName,_that.deviceId,_that.deviceName,_that.clockedInAt,_that.clockedOutAt,_that.attendedOn,_that.inSource,_that.outSource,_that.autoClosed,_that.notes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  String staffId,  String? staffName,  String branchId,  String branchName,  String? deviceId,  String? deviceName,  DateTime clockedInAt,  DateTime? clockedOutAt, @PlainDateConverter()  DateTime attendedOn,  String inSource,  String? outSource,  bool autoClosed,  String? notes)?  $default,) {final _that = this;
switch (_that) {
case _StaffShift() when $default != null:
return $default(_that.id,_that.orgId,_that.staffId,_that.staffName,_that.branchId,_that.branchName,_that.deviceId,_that.deviceName,_that.clockedInAt,_that.clockedOutAt,_that.attendedOn,_that.inSource,_that.outSource,_that.autoClosed,_that.notes);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _StaffShift extends StaffShift {
  const _StaffShift({required this.id, required this.orgId, required this.staffId, this.staffName, required this.branchId, required this.branchName, this.deviceId, this.deviceName, required this.clockedInAt, this.clockedOutAt, @PlainDateConverter() required this.attendedOn, required this.inSource, this.outSource, this.autoClosed = false, this.notes}): super._();
  factory _StaffShift.fromJson(Map<String, dynamic> json) => _$StaffShiftFromJson(json);

@override final  String id;
@override final  String orgId;
@override final  String staffId;
@override final  String? staffName;
@override final  String branchId;
@override final  String branchName;
@override final  String? deviceId;
@override final  String? deviceName;
@override final  DateTime clockedInAt;
@override final  DateTime? clockedOutAt;
@override@PlainDateConverter() final  DateTime attendedOn;
/// `card`, `offline_card` or `manual` (a check constraint, not an enum).
@override final  String inSource;
@override final  String? outSource;
@override@JsonKey() final  bool autoClosed;
@override final  String? notes;

/// Create a copy of StaffShift
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StaffShiftCopyWith<_StaffShift> get copyWith => __$StaffShiftCopyWithImpl<_StaffShift>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StaffShiftToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StaffShift&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.staffId, staffId) || other.staffId == staffId)&&(identical(other.staffName, staffName) || other.staffName == staffName)&&(identical(other.branchId, branchId) || other.branchId == branchId)&&(identical(other.branchName, branchName) || other.branchName == branchName)&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.deviceName, deviceName) || other.deviceName == deviceName)&&(identical(other.clockedInAt, clockedInAt) || other.clockedInAt == clockedInAt)&&(identical(other.clockedOutAt, clockedOutAt) || other.clockedOutAt == clockedOutAt)&&(identical(other.attendedOn, attendedOn) || other.attendedOn == attendedOn)&&(identical(other.inSource, inSource) || other.inSource == inSource)&&(identical(other.outSource, outSource) || other.outSource == outSource)&&(identical(other.autoClosed, autoClosed) || other.autoClosed == autoClosed)&&(identical(other.notes, notes) || other.notes == notes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,staffId,staffName,branchId,branchName,deviceId,deviceName,clockedInAt,clockedOutAt,attendedOn,inSource,outSource,autoClosed,notes);

@override
String toString() {
  return 'StaffShift(id: $id, orgId: $orgId, staffId: $staffId, staffName: $staffName, branchId: $branchId, branchName: $branchName, deviceId: $deviceId, deviceName: $deviceName, clockedInAt: $clockedInAt, clockedOutAt: $clockedOutAt, attendedOn: $attendedOn, inSource: $inSource, outSource: $outSource, autoClosed: $autoClosed, notes: $notes)';
}


}

/// @nodoc
abstract mixin class _$StaffShiftCopyWith<$Res> implements $StaffShiftCopyWith<$Res> {
  factory _$StaffShiftCopyWith(_StaffShift value, $Res Function(_StaffShift) _then) = __$StaffShiftCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, String staffId, String? staffName, String branchId, String branchName, String? deviceId, String? deviceName, DateTime clockedInAt, DateTime? clockedOutAt,@PlainDateConverter() DateTime attendedOn, String inSource, String? outSource, bool autoClosed, String? notes
});




}
/// @nodoc
class __$StaffShiftCopyWithImpl<$Res>
    implements _$StaffShiftCopyWith<$Res> {
  __$StaffShiftCopyWithImpl(this._self, this._then);

  final _StaffShift _self;
  final $Res Function(_StaffShift) _then;

/// Create a copy of StaffShift
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? staffId = null,Object? staffName = freezed,Object? branchId = null,Object? branchName = null,Object? deviceId = freezed,Object? deviceName = freezed,Object? clockedInAt = null,Object? clockedOutAt = freezed,Object? attendedOn = null,Object? inSource = null,Object? outSource = freezed,Object? autoClosed = null,Object? notes = freezed,}) {
  return _then(_StaffShift(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,staffId: null == staffId ? _self.staffId : staffId // ignore: cast_nullable_to_non_nullable
as String,staffName: freezed == staffName ? _self.staffName : staffName // ignore: cast_nullable_to_non_nullable
as String?,branchId: null == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String,branchName: null == branchName ? _self.branchName : branchName // ignore: cast_nullable_to_non_nullable
as String,deviceId: freezed == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String?,deviceName: freezed == deviceName ? _self.deviceName : deviceName // ignore: cast_nullable_to_non_nullable
as String?,clockedInAt: null == clockedInAt ? _self.clockedInAt : clockedInAt // ignore: cast_nullable_to_non_nullable
as DateTime,clockedOutAt: freezed == clockedOutAt ? _self.clockedOutAt : clockedOutAt // ignore: cast_nullable_to_non_nullable
as DateTime?,attendedOn: null == attendedOn ? _self.attendedOn : attendedOn // ignore: cast_nullable_to_non_nullable
as DateTime,inSource: null == inSource ? _self.inSource : inSource // ignore: cast_nullable_to_non_nullable
as String,outSource: freezed == outSource ? _self.outSource : outSource // ignore: cast_nullable_to_non_nullable
as String?,autoClosed: null == autoClosed ? _self.autoClosed : autoClosed // ignore: cast_nullable_to_non_nullable
as bool,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
