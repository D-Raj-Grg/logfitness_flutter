// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'renewal_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RenewalRequest {

 String get id; String get orgId; String get memberId;/// What the member typed on the balance page. Not necessarily the phone
/// on their record -- that difference is the "Typed on the page" line.
 String? get phone;/// The member's own note from the balance page.
 String? get note; RenewalRequestStatus get status; int get requestCount; DateTime get requestedAt; DateTime get lastRequestedAt; String? get handledBy; DateTime? get handledAt;/// The desk's note on closing it. Never shown to the member.
 String? get handledNote;
/// Create a copy of RenewalRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RenewalRequestCopyWith<RenewalRequest> get copyWith => _$RenewalRequestCopyWithImpl<RenewalRequest>(this as RenewalRequest, _$identity);

  /// Serializes this RenewalRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RenewalRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.note, note) || other.note == note)&&(identical(other.status, status) || other.status == status)&&(identical(other.requestCount, requestCount) || other.requestCount == requestCount)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.lastRequestedAt, lastRequestedAt) || other.lastRequestedAt == lastRequestedAt)&&(identical(other.handledBy, handledBy) || other.handledBy == handledBy)&&(identical(other.handledAt, handledAt) || other.handledAt == handledAt)&&(identical(other.handledNote, handledNote) || other.handledNote == handledNote));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,memberId,phone,note,status,requestCount,requestedAt,lastRequestedAt,handledBy,handledAt,handledNote);

@override
String toString() {
  return 'RenewalRequest(id: $id, orgId: $orgId, memberId: $memberId, phone: $phone, note: $note, status: $status, requestCount: $requestCount, requestedAt: $requestedAt, lastRequestedAt: $lastRequestedAt, handledBy: $handledBy, handledAt: $handledAt, handledNote: $handledNote)';
}


}

/// @nodoc
abstract mixin class $RenewalRequestCopyWith<$Res>  {
  factory $RenewalRequestCopyWith(RenewalRequest value, $Res Function(RenewalRequest) _then) = _$RenewalRequestCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, String memberId, String? phone, String? note, RenewalRequestStatus status, int requestCount, DateTime requestedAt, DateTime lastRequestedAt, String? handledBy, DateTime? handledAt, String? handledNote
});




}
/// @nodoc
class _$RenewalRequestCopyWithImpl<$Res>
    implements $RenewalRequestCopyWith<$Res> {
  _$RenewalRequestCopyWithImpl(this._self, this._then);

  final RenewalRequest _self;
  final $Res Function(RenewalRequest) _then;

/// Create a copy of RenewalRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? memberId = null,Object? phone = freezed,Object? note = freezed,Object? status = null,Object? requestCount = null,Object? requestedAt = null,Object? lastRequestedAt = null,Object? handledBy = freezed,Object? handledAt = freezed,Object? handledNote = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RenewalRequestStatus,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastRequestedAt: null == lastRequestedAt ? _self.lastRequestedAt : lastRequestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,handledBy: freezed == handledBy ? _self.handledBy : handledBy // ignore: cast_nullable_to_non_nullable
as String?,handledAt: freezed == handledAt ? _self.handledAt : handledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,handledNote: freezed == handledNote ? _self.handledNote : handledNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RenewalRequest].
extension RenewalRequestPatterns on RenewalRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RenewalRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RenewalRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RenewalRequest value)  $default,){
final _that = this;
switch (_that) {
case _RenewalRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RenewalRequest value)?  $default,){
final _that = this;
switch (_that) {
case _RenewalRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  String memberId,  String? phone,  String? note,  RenewalRequestStatus status,  int requestCount,  DateTime requestedAt,  DateTime lastRequestedAt,  String? handledBy,  DateTime? handledAt,  String? handledNote)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RenewalRequest() when $default != null:
return $default(_that.id,_that.orgId,_that.memberId,_that.phone,_that.note,_that.status,_that.requestCount,_that.requestedAt,_that.lastRequestedAt,_that.handledBy,_that.handledAt,_that.handledNote);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  String memberId,  String? phone,  String? note,  RenewalRequestStatus status,  int requestCount,  DateTime requestedAt,  DateTime lastRequestedAt,  String? handledBy,  DateTime? handledAt,  String? handledNote)  $default,) {final _that = this;
switch (_that) {
case _RenewalRequest():
return $default(_that.id,_that.orgId,_that.memberId,_that.phone,_that.note,_that.status,_that.requestCount,_that.requestedAt,_that.lastRequestedAt,_that.handledBy,_that.handledAt,_that.handledNote);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  String memberId,  String? phone,  String? note,  RenewalRequestStatus status,  int requestCount,  DateTime requestedAt,  DateTime lastRequestedAt,  String? handledBy,  DateTime? handledAt,  String? handledNote)?  $default,) {final _that = this;
switch (_that) {
case _RenewalRequest() when $default != null:
return $default(_that.id,_that.orgId,_that.memberId,_that.phone,_that.note,_that.status,_that.requestCount,_that.requestedAt,_that.lastRequestedAt,_that.handledBy,_that.handledAt,_that.handledNote);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _RenewalRequest implements RenewalRequest {
  const _RenewalRequest({required this.id, required this.orgId, required this.memberId, this.phone, this.note, required this.status, required this.requestCount, required this.requestedAt, required this.lastRequestedAt, this.handledBy, this.handledAt, this.handledNote});
  factory _RenewalRequest.fromJson(Map<String, dynamic> json) => _$RenewalRequestFromJson(json);

@override final  String id;
@override final  String orgId;
@override final  String memberId;
/// What the member typed on the balance page. Not necessarily the phone
/// on their record -- that difference is the "Typed on the page" line.
@override final  String? phone;
/// The member's own note from the balance page.
@override final  String? note;
@override final  RenewalRequestStatus status;
@override final  int requestCount;
@override final  DateTime requestedAt;
@override final  DateTime lastRequestedAt;
@override final  String? handledBy;
@override final  DateTime? handledAt;
/// The desk's note on closing it. Never shown to the member.
@override final  String? handledNote;

/// Create a copy of RenewalRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RenewalRequestCopyWith<_RenewalRequest> get copyWith => __$RenewalRequestCopyWithImpl<_RenewalRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RenewalRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RenewalRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.note, note) || other.note == note)&&(identical(other.status, status) || other.status == status)&&(identical(other.requestCount, requestCount) || other.requestCount == requestCount)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.lastRequestedAt, lastRequestedAt) || other.lastRequestedAt == lastRequestedAt)&&(identical(other.handledBy, handledBy) || other.handledBy == handledBy)&&(identical(other.handledAt, handledAt) || other.handledAt == handledAt)&&(identical(other.handledNote, handledNote) || other.handledNote == handledNote));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,memberId,phone,note,status,requestCount,requestedAt,lastRequestedAt,handledBy,handledAt,handledNote);

@override
String toString() {
  return 'RenewalRequest(id: $id, orgId: $orgId, memberId: $memberId, phone: $phone, note: $note, status: $status, requestCount: $requestCount, requestedAt: $requestedAt, lastRequestedAt: $lastRequestedAt, handledBy: $handledBy, handledAt: $handledAt, handledNote: $handledNote)';
}


}

/// @nodoc
abstract mixin class _$RenewalRequestCopyWith<$Res> implements $RenewalRequestCopyWith<$Res> {
  factory _$RenewalRequestCopyWith(_RenewalRequest value, $Res Function(_RenewalRequest) _then) = __$RenewalRequestCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, String memberId, String? phone, String? note, RenewalRequestStatus status, int requestCount, DateTime requestedAt, DateTime lastRequestedAt, String? handledBy, DateTime? handledAt, String? handledNote
});




}
/// @nodoc
class __$RenewalRequestCopyWithImpl<$Res>
    implements _$RenewalRequestCopyWith<$Res> {
  __$RenewalRequestCopyWithImpl(this._self, this._then);

  final _RenewalRequest _self;
  final $Res Function(_RenewalRequest) _then;

/// Create a copy of RenewalRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? memberId = null,Object? phone = freezed,Object? note = freezed,Object? status = null,Object? requestCount = null,Object? requestedAt = null,Object? lastRequestedAt = null,Object? handledBy = freezed,Object? handledAt = freezed,Object? handledNote = freezed,}) {
  return _then(_RenewalRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RenewalRequestStatus,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastRequestedAt: null == lastRequestedAt ? _self.lastRequestedAt : lastRequestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,handledBy: freezed == handledBy ? _self.handledBy : handledBy // ignore: cast_nullable_to_non_nullable
as String?,handledAt: freezed == handledAt ? _self.handledAt : handledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,handledNote: freezed == handledNote ? _self.handledNote : handledNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$RenewalRequestMember {

 String get id; String get fullName; String get memberCode; String get phone; String? get currentPlanName;@NullablePlainDateConverter() DateTime? get membershipEndDate;/// Against the org's today, by the view. Never recomputed here.
 int? get daysToExpiry; String get homeBranchId;/// The printed card number, when the member holds a card from stock.
 int? get cardNo;
/// Create a copy of RenewalRequestMember
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RenewalRequestMemberCopyWith<RenewalRequestMember> get copyWith => _$RenewalRequestMemberCopyWithImpl<RenewalRequestMember>(this as RenewalRequestMember, _$identity);

  /// Serializes this RenewalRequestMember to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RenewalRequestMember&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.currentPlanName, currentPlanName) || other.currentPlanName == currentPlanName)&&(identical(other.membershipEndDate, membershipEndDate) || other.membershipEndDate == membershipEndDate)&&(identical(other.daysToExpiry, daysToExpiry) || other.daysToExpiry == daysToExpiry)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fullName,memberCode,phone,currentPlanName,membershipEndDate,daysToExpiry,homeBranchId,cardNo);

@override
String toString() {
  return 'RenewalRequestMember(id: $id, fullName: $fullName, memberCode: $memberCode, phone: $phone, currentPlanName: $currentPlanName, membershipEndDate: $membershipEndDate, daysToExpiry: $daysToExpiry, homeBranchId: $homeBranchId, cardNo: $cardNo)';
}


}

/// @nodoc
abstract mixin class $RenewalRequestMemberCopyWith<$Res>  {
  factory $RenewalRequestMemberCopyWith(RenewalRequestMember value, $Res Function(RenewalRequestMember) _then) = _$RenewalRequestMemberCopyWithImpl;
@useResult
$Res call({
 String id, String fullName, String memberCode, String phone, String? currentPlanName,@NullablePlainDateConverter() DateTime? membershipEndDate, int? daysToExpiry, String homeBranchId, int? cardNo
});




}
/// @nodoc
class _$RenewalRequestMemberCopyWithImpl<$Res>
    implements $RenewalRequestMemberCopyWith<$Res> {
  _$RenewalRequestMemberCopyWithImpl(this._self, this._then);

  final RenewalRequestMember _self;
  final $Res Function(RenewalRequestMember) _then;

/// Create a copy of RenewalRequestMember
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fullName = null,Object? memberCode = null,Object? phone = null,Object? currentPlanName = freezed,Object? membershipEndDate = freezed,Object? daysToExpiry = freezed,Object? homeBranchId = null,Object? cardNo = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: null == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,currentPlanName: freezed == currentPlanName ? _self.currentPlanName : currentPlanName // ignore: cast_nullable_to_non_nullable
as String?,membershipEndDate: freezed == membershipEndDate ? _self.membershipEndDate : membershipEndDate // ignore: cast_nullable_to_non_nullable
as DateTime?,daysToExpiry: freezed == daysToExpiry ? _self.daysToExpiry : daysToExpiry // ignore: cast_nullable_to_non_nullable
as int?,homeBranchId: null == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String,cardNo: freezed == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [RenewalRequestMember].
extension RenewalRequestMemberPatterns on RenewalRequestMember {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RenewalRequestMember value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RenewalRequestMember() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RenewalRequestMember value)  $default,){
final _that = this;
switch (_that) {
case _RenewalRequestMember():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RenewalRequestMember value)?  $default,){
final _that = this;
switch (_that) {
case _RenewalRequestMember() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fullName,  String memberCode,  String phone,  String? currentPlanName, @NullablePlainDateConverter()  DateTime? membershipEndDate,  int? daysToExpiry,  String homeBranchId,  int? cardNo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RenewalRequestMember() when $default != null:
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.currentPlanName,_that.membershipEndDate,_that.daysToExpiry,_that.homeBranchId,_that.cardNo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fullName,  String memberCode,  String phone,  String? currentPlanName, @NullablePlainDateConverter()  DateTime? membershipEndDate,  int? daysToExpiry,  String homeBranchId,  int? cardNo)  $default,) {final _that = this;
switch (_that) {
case _RenewalRequestMember():
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.currentPlanName,_that.membershipEndDate,_that.daysToExpiry,_that.homeBranchId,_that.cardNo);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fullName,  String memberCode,  String phone,  String? currentPlanName, @NullablePlainDateConverter()  DateTime? membershipEndDate,  int? daysToExpiry,  String homeBranchId,  int? cardNo)?  $default,) {final _that = this;
switch (_that) {
case _RenewalRequestMember() when $default != null:
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.currentPlanName,_that.membershipEndDate,_that.daysToExpiry,_that.homeBranchId,_that.cardNo);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _RenewalRequestMember implements RenewalRequestMember {
  const _RenewalRequestMember({required this.id, required this.fullName, required this.memberCode, required this.phone, this.currentPlanName, @NullablePlainDateConverter() this.membershipEndDate, this.daysToExpiry, required this.homeBranchId, this.cardNo});
  factory _RenewalRequestMember.fromJson(Map<String, dynamic> json) => _$RenewalRequestMemberFromJson(json);

@override final  String id;
@override final  String fullName;
@override final  String memberCode;
@override final  String phone;
@override final  String? currentPlanName;
@override@NullablePlainDateConverter() final  DateTime? membershipEndDate;
/// Against the org's today, by the view. Never recomputed here.
@override final  int? daysToExpiry;
@override final  String homeBranchId;
/// The printed card number, when the member holds a card from stock.
@override final  int? cardNo;

/// Create a copy of RenewalRequestMember
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RenewalRequestMemberCopyWith<_RenewalRequestMember> get copyWith => __$RenewalRequestMemberCopyWithImpl<_RenewalRequestMember>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RenewalRequestMemberToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RenewalRequestMember&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.currentPlanName, currentPlanName) || other.currentPlanName == currentPlanName)&&(identical(other.membershipEndDate, membershipEndDate) || other.membershipEndDate == membershipEndDate)&&(identical(other.daysToExpiry, daysToExpiry) || other.daysToExpiry == daysToExpiry)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fullName,memberCode,phone,currentPlanName,membershipEndDate,daysToExpiry,homeBranchId,cardNo);

@override
String toString() {
  return 'RenewalRequestMember(id: $id, fullName: $fullName, memberCode: $memberCode, phone: $phone, currentPlanName: $currentPlanName, membershipEndDate: $membershipEndDate, daysToExpiry: $daysToExpiry, homeBranchId: $homeBranchId, cardNo: $cardNo)';
}


}

/// @nodoc
abstract mixin class _$RenewalRequestMemberCopyWith<$Res> implements $RenewalRequestMemberCopyWith<$Res> {
  factory _$RenewalRequestMemberCopyWith(_RenewalRequestMember value, $Res Function(_RenewalRequestMember) _then) = __$RenewalRequestMemberCopyWithImpl;
@override @useResult
$Res call({
 String id, String fullName, String memberCode, String phone, String? currentPlanName,@NullablePlainDateConverter() DateTime? membershipEndDate, int? daysToExpiry, String homeBranchId, int? cardNo
});




}
/// @nodoc
class __$RenewalRequestMemberCopyWithImpl<$Res>
    implements _$RenewalRequestMemberCopyWith<$Res> {
  __$RenewalRequestMemberCopyWithImpl(this._self, this._then);

  final _RenewalRequestMember _self;
  final $Res Function(_RenewalRequestMember) _then;

/// Create a copy of RenewalRequestMember
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fullName = null,Object? memberCode = null,Object? phone = null,Object? currentPlanName = freezed,Object? membershipEndDate = freezed,Object? daysToExpiry = freezed,Object? homeBranchId = null,Object? cardNo = freezed,}) {
  return _then(_RenewalRequestMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: null == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,currentPlanName: freezed == currentPlanName ? _self.currentPlanName : currentPlanName // ignore: cast_nullable_to_non_nullable
as String?,membershipEndDate: freezed == membershipEndDate ? _self.membershipEndDate : membershipEndDate // ignore: cast_nullable_to_non_nullable
as DateTime?,daysToExpiry: freezed == daysToExpiry ? _self.daysToExpiry : daysToExpiry // ignore: cast_nullable_to_non_nullable
as int?,homeBranchId: null == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String,cardNo: freezed == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
