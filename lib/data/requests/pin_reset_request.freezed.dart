// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pin_reset_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PinResetRequest {

 String get id; String get orgId; String get memberId; PinResetRequestStatus get status; int get requestCount; DateTime get requestedAt; DateTime get lastRequestedAt;/// How it was closed: 'sms' (a new PIN was texted) or 'desk'. Null while
/// pending and for a dismissed request.
 String? get delivery; String? get handledBy; DateTime? get handledAt;
/// Create a copy of PinResetRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PinResetRequestCopyWith<PinResetRequest> get copyWith => _$PinResetRequestCopyWithImpl<PinResetRequest>(this as PinResetRequest, _$identity);

  /// Serializes this PinResetRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PinResetRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.status, status) || other.status == status)&&(identical(other.requestCount, requestCount) || other.requestCount == requestCount)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.lastRequestedAt, lastRequestedAt) || other.lastRequestedAt == lastRequestedAt)&&(identical(other.delivery, delivery) || other.delivery == delivery)&&(identical(other.handledBy, handledBy) || other.handledBy == handledBy)&&(identical(other.handledAt, handledAt) || other.handledAt == handledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,memberId,status,requestCount,requestedAt,lastRequestedAt,delivery,handledBy,handledAt);

@override
String toString() {
  return 'PinResetRequest(id: $id, orgId: $orgId, memberId: $memberId, status: $status, requestCount: $requestCount, requestedAt: $requestedAt, lastRequestedAt: $lastRequestedAt, delivery: $delivery, handledBy: $handledBy, handledAt: $handledAt)';
}


}

/// @nodoc
abstract mixin class $PinResetRequestCopyWith<$Res>  {
  factory $PinResetRequestCopyWith(PinResetRequest value, $Res Function(PinResetRequest) _then) = _$PinResetRequestCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, String memberId, PinResetRequestStatus status, int requestCount, DateTime requestedAt, DateTime lastRequestedAt, String? delivery, String? handledBy, DateTime? handledAt
});




}
/// @nodoc
class _$PinResetRequestCopyWithImpl<$Res>
    implements $PinResetRequestCopyWith<$Res> {
  _$PinResetRequestCopyWithImpl(this._self, this._then);

  final PinResetRequest _self;
  final $Res Function(PinResetRequest) _then;

/// Create a copy of PinResetRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? memberId = null,Object? status = null,Object? requestCount = null,Object? requestedAt = null,Object? lastRequestedAt = null,Object? delivery = freezed,Object? handledBy = freezed,Object? handledAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PinResetRequestStatus,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastRequestedAt: null == lastRequestedAt ? _self.lastRequestedAt : lastRequestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,delivery: freezed == delivery ? _self.delivery : delivery // ignore: cast_nullable_to_non_nullable
as String?,handledBy: freezed == handledBy ? _self.handledBy : handledBy // ignore: cast_nullable_to_non_nullable
as String?,handledAt: freezed == handledAt ? _self.handledAt : handledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PinResetRequest].
extension PinResetRequestPatterns on PinResetRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PinResetRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PinResetRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PinResetRequest value)  $default,){
final _that = this;
switch (_that) {
case _PinResetRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PinResetRequest value)?  $default,){
final _that = this;
switch (_that) {
case _PinResetRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  String memberId,  PinResetRequestStatus status,  int requestCount,  DateTime requestedAt,  DateTime lastRequestedAt,  String? delivery,  String? handledBy,  DateTime? handledAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PinResetRequest() when $default != null:
return $default(_that.id,_that.orgId,_that.memberId,_that.status,_that.requestCount,_that.requestedAt,_that.lastRequestedAt,_that.delivery,_that.handledBy,_that.handledAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  String memberId,  PinResetRequestStatus status,  int requestCount,  DateTime requestedAt,  DateTime lastRequestedAt,  String? delivery,  String? handledBy,  DateTime? handledAt)  $default,) {final _that = this;
switch (_that) {
case _PinResetRequest():
return $default(_that.id,_that.orgId,_that.memberId,_that.status,_that.requestCount,_that.requestedAt,_that.lastRequestedAt,_that.delivery,_that.handledBy,_that.handledAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  String memberId,  PinResetRequestStatus status,  int requestCount,  DateTime requestedAt,  DateTime lastRequestedAt,  String? delivery,  String? handledBy,  DateTime? handledAt)?  $default,) {final _that = this;
switch (_that) {
case _PinResetRequest() when $default != null:
return $default(_that.id,_that.orgId,_that.memberId,_that.status,_that.requestCount,_that.requestedAt,_that.lastRequestedAt,_that.delivery,_that.handledBy,_that.handledAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PinResetRequest implements PinResetRequest {
  const _PinResetRequest({required this.id, required this.orgId, required this.memberId, required this.status, required this.requestCount, required this.requestedAt, required this.lastRequestedAt, this.delivery, this.handledBy, this.handledAt});
  factory _PinResetRequest.fromJson(Map<String, dynamic> json) => _$PinResetRequestFromJson(json);

@override final  String id;
@override final  String orgId;
@override final  String memberId;
@override final  PinResetRequestStatus status;
@override final  int requestCount;
@override final  DateTime requestedAt;
@override final  DateTime lastRequestedAt;
/// How it was closed: 'sms' (a new PIN was texted) or 'desk'. Null while
/// pending and for a dismissed request.
@override final  String? delivery;
@override final  String? handledBy;
@override final  DateTime? handledAt;

/// Create a copy of PinResetRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PinResetRequestCopyWith<_PinResetRequest> get copyWith => __$PinResetRequestCopyWithImpl<_PinResetRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PinResetRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PinResetRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.status, status) || other.status == status)&&(identical(other.requestCount, requestCount) || other.requestCount == requestCount)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.lastRequestedAt, lastRequestedAt) || other.lastRequestedAt == lastRequestedAt)&&(identical(other.delivery, delivery) || other.delivery == delivery)&&(identical(other.handledBy, handledBy) || other.handledBy == handledBy)&&(identical(other.handledAt, handledAt) || other.handledAt == handledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,memberId,status,requestCount,requestedAt,lastRequestedAt,delivery,handledBy,handledAt);

@override
String toString() {
  return 'PinResetRequest(id: $id, orgId: $orgId, memberId: $memberId, status: $status, requestCount: $requestCount, requestedAt: $requestedAt, lastRequestedAt: $lastRequestedAt, delivery: $delivery, handledBy: $handledBy, handledAt: $handledAt)';
}


}

/// @nodoc
abstract mixin class _$PinResetRequestCopyWith<$Res> implements $PinResetRequestCopyWith<$Res> {
  factory _$PinResetRequestCopyWith(_PinResetRequest value, $Res Function(_PinResetRequest) _then) = __$PinResetRequestCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, String memberId, PinResetRequestStatus status, int requestCount, DateTime requestedAt, DateTime lastRequestedAt, String? delivery, String? handledBy, DateTime? handledAt
});




}
/// @nodoc
class __$PinResetRequestCopyWithImpl<$Res>
    implements _$PinResetRequestCopyWith<$Res> {
  __$PinResetRequestCopyWithImpl(this._self, this._then);

  final _PinResetRequest _self;
  final $Res Function(_PinResetRequest) _then;

/// Create a copy of PinResetRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? memberId = null,Object? status = null,Object? requestCount = null,Object? requestedAt = null,Object? lastRequestedAt = null,Object? delivery = freezed,Object? handledBy = freezed,Object? handledAt = freezed,}) {
  return _then(_PinResetRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PinResetRequestStatus,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastRequestedAt: null == lastRequestedAt ? _self.lastRequestedAt : lastRequestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,delivery: freezed == delivery ? _self.delivery : delivery // ignore: cast_nullable_to_non_nullable
as String?,handledBy: freezed == handledBy ? _self.handledBy : handledBy // ignore: cast_nullable_to_non_nullable
as String?,handledAt: freezed == handledAt ? _self.handledAt : handledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$PinResetRequestMember {

 String get id; String get fullName; String get memberCode; String get phone; String get homeBranchId; int? get cardNo;
/// Create a copy of PinResetRequestMember
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PinResetRequestMemberCopyWith<PinResetRequestMember> get copyWith => _$PinResetRequestMemberCopyWithImpl<PinResetRequestMember>(this as PinResetRequestMember, _$identity);

  /// Serializes this PinResetRequestMember to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PinResetRequestMember&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fullName,memberCode,phone,homeBranchId,cardNo);

@override
String toString() {
  return 'PinResetRequestMember(id: $id, fullName: $fullName, memberCode: $memberCode, phone: $phone, homeBranchId: $homeBranchId, cardNo: $cardNo)';
}


}

/// @nodoc
abstract mixin class $PinResetRequestMemberCopyWith<$Res>  {
  factory $PinResetRequestMemberCopyWith(PinResetRequestMember value, $Res Function(PinResetRequestMember) _then) = _$PinResetRequestMemberCopyWithImpl;
@useResult
$Res call({
 String id, String fullName, String memberCode, String phone, String homeBranchId, int? cardNo
});




}
/// @nodoc
class _$PinResetRequestMemberCopyWithImpl<$Res>
    implements $PinResetRequestMemberCopyWith<$Res> {
  _$PinResetRequestMemberCopyWithImpl(this._self, this._then);

  final PinResetRequestMember _self;
  final $Res Function(PinResetRequestMember) _then;

/// Create a copy of PinResetRequestMember
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fullName = null,Object? memberCode = null,Object? phone = null,Object? homeBranchId = null,Object? cardNo = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: null == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,homeBranchId: null == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String,cardNo: freezed == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [PinResetRequestMember].
extension PinResetRequestMemberPatterns on PinResetRequestMember {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PinResetRequestMember value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PinResetRequestMember() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PinResetRequestMember value)  $default,){
final _that = this;
switch (_that) {
case _PinResetRequestMember():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PinResetRequestMember value)?  $default,){
final _that = this;
switch (_that) {
case _PinResetRequestMember() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fullName,  String memberCode,  String phone,  String homeBranchId,  int? cardNo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PinResetRequestMember() when $default != null:
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.homeBranchId,_that.cardNo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fullName,  String memberCode,  String phone,  String homeBranchId,  int? cardNo)  $default,) {final _that = this;
switch (_that) {
case _PinResetRequestMember():
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.homeBranchId,_that.cardNo);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fullName,  String memberCode,  String phone,  String homeBranchId,  int? cardNo)?  $default,) {final _that = this;
switch (_that) {
case _PinResetRequestMember() when $default != null:
return $default(_that.id,_that.fullName,_that.memberCode,_that.phone,_that.homeBranchId,_that.cardNo);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PinResetRequestMember implements PinResetRequestMember {
  const _PinResetRequestMember({required this.id, required this.fullName, required this.memberCode, required this.phone, required this.homeBranchId, this.cardNo});
  factory _PinResetRequestMember.fromJson(Map<String, dynamic> json) => _$PinResetRequestMemberFromJson(json);

@override final  String id;
@override final  String fullName;
@override final  String memberCode;
@override final  String phone;
@override final  String homeBranchId;
@override final  int? cardNo;

/// Create a copy of PinResetRequestMember
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PinResetRequestMemberCopyWith<_PinResetRequestMember> get copyWith => __$PinResetRequestMemberCopyWithImpl<_PinResetRequestMember>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PinResetRequestMemberToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PinResetRequestMember&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fullName,memberCode,phone,homeBranchId,cardNo);

@override
String toString() {
  return 'PinResetRequestMember(id: $id, fullName: $fullName, memberCode: $memberCode, phone: $phone, homeBranchId: $homeBranchId, cardNo: $cardNo)';
}


}

/// @nodoc
abstract mixin class _$PinResetRequestMemberCopyWith<$Res> implements $PinResetRequestMemberCopyWith<$Res> {
  factory _$PinResetRequestMemberCopyWith(_PinResetRequestMember value, $Res Function(_PinResetRequestMember) _then) = __$PinResetRequestMemberCopyWithImpl;
@override @useResult
$Res call({
 String id, String fullName, String memberCode, String phone, String homeBranchId, int? cardNo
});




}
/// @nodoc
class __$PinResetRequestMemberCopyWithImpl<$Res>
    implements _$PinResetRequestMemberCopyWith<$Res> {
  __$PinResetRequestMemberCopyWithImpl(this._self, this._then);

  final _PinResetRequestMember _self;
  final $Res Function(_PinResetRequestMember) _then;

/// Create a copy of PinResetRequestMember
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fullName = null,Object? memberCode = null,Object? phone = null,Object? homeBranchId = null,Object? cardNo = freezed,}) {
  return _then(_PinResetRequestMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: null == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,homeBranchId: null == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String,cardNo: freezed == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
