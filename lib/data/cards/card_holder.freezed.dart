// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_holder.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CardHolder {

 String get memberId; String get orgId; String get homeBranchId; String get fullName; String get memberCode; String get phone; MemberStatus get memberStatus;/// The live card's chip. Null for [CardHolderKind.none].
 String? get cardUid; DateTime? get cardSince;/// The printed number, for [CardHolderKind.printed] only.
 int? get cardNo; String? get cardNoText; CardHolderKind get cardKind;
/// Create a copy of CardHolder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardHolderCopyWith<CardHolder> get copyWith => _$CardHolderCopyWithImpl<CardHolder>(this as CardHolder, _$identity);

  /// Serializes this CardHolder to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardHolder&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.memberStatus, memberStatus) || other.memberStatus == memberStatus)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.cardSince, cardSince) || other.cardSince == cardSince)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo)&&(identical(other.cardNoText, cardNoText) || other.cardNoText == cardNoText)&&(identical(other.cardKind, cardKind) || other.cardKind == cardKind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,orgId,homeBranchId,fullName,memberCode,phone,memberStatus,cardUid,cardSince,cardNo,cardNoText,cardKind);

@override
String toString() {
  return 'CardHolder(memberId: $memberId, orgId: $orgId, homeBranchId: $homeBranchId, fullName: $fullName, memberCode: $memberCode, phone: $phone, memberStatus: $memberStatus, cardUid: $cardUid, cardSince: $cardSince, cardNo: $cardNo, cardNoText: $cardNoText, cardKind: $cardKind)';
}


}

/// @nodoc
abstract mixin class $CardHolderCopyWith<$Res>  {
  factory $CardHolderCopyWith(CardHolder value, $Res Function(CardHolder) _then) = _$CardHolderCopyWithImpl;
@useResult
$Res call({
 String memberId, String orgId, String homeBranchId, String fullName, String memberCode, String phone, MemberStatus memberStatus, String? cardUid, DateTime? cardSince, int? cardNo, String? cardNoText, CardHolderKind cardKind
});




}
/// @nodoc
class _$CardHolderCopyWithImpl<$Res>
    implements $CardHolderCopyWith<$Res> {
  _$CardHolderCopyWithImpl(this._self, this._then);

  final CardHolder _self;
  final $Res Function(CardHolder) _then;

/// Create a copy of CardHolder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? orgId = null,Object? homeBranchId = null,Object? fullName = null,Object? memberCode = null,Object? phone = null,Object? memberStatus = null,Object? cardUid = freezed,Object? cardSince = freezed,Object? cardNo = freezed,Object? cardNoText = freezed,Object? cardKind = null,}) {
  return _then(_self.copyWith(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,homeBranchId: null == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: null == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,memberStatus: null == memberStatus ? _self.memberStatus : memberStatus // ignore: cast_nullable_to_non_nullable
as MemberStatus,cardUid: freezed == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String?,cardSince: freezed == cardSince ? _self.cardSince : cardSince // ignore: cast_nullable_to_non_nullable
as DateTime?,cardNo: freezed == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int?,cardNoText: freezed == cardNoText ? _self.cardNoText : cardNoText // ignore: cast_nullable_to_non_nullable
as String?,cardKind: null == cardKind ? _self.cardKind : cardKind // ignore: cast_nullable_to_non_nullable
as CardHolderKind,
  ));
}

}


/// Adds pattern-matching-related methods to [CardHolder].
extension CardHolderPatterns on CardHolder {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardHolder value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardHolder() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardHolder value)  $default,){
final _that = this;
switch (_that) {
case _CardHolder():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardHolder value)?  $default,){
final _that = this;
switch (_that) {
case _CardHolder() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String memberId,  String orgId,  String homeBranchId,  String fullName,  String memberCode,  String phone,  MemberStatus memberStatus,  String? cardUid,  DateTime? cardSince,  int? cardNo,  String? cardNoText,  CardHolderKind cardKind)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardHolder() when $default != null:
return $default(_that.memberId,_that.orgId,_that.homeBranchId,_that.fullName,_that.memberCode,_that.phone,_that.memberStatus,_that.cardUid,_that.cardSince,_that.cardNo,_that.cardNoText,_that.cardKind);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String memberId,  String orgId,  String homeBranchId,  String fullName,  String memberCode,  String phone,  MemberStatus memberStatus,  String? cardUid,  DateTime? cardSince,  int? cardNo,  String? cardNoText,  CardHolderKind cardKind)  $default,) {final _that = this;
switch (_that) {
case _CardHolder():
return $default(_that.memberId,_that.orgId,_that.homeBranchId,_that.fullName,_that.memberCode,_that.phone,_that.memberStatus,_that.cardUid,_that.cardSince,_that.cardNo,_that.cardNoText,_that.cardKind);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String memberId,  String orgId,  String homeBranchId,  String fullName,  String memberCode,  String phone,  MemberStatus memberStatus,  String? cardUid,  DateTime? cardSince,  int? cardNo,  String? cardNoText,  CardHolderKind cardKind)?  $default,) {final _that = this;
switch (_that) {
case _CardHolder() when $default != null:
return $default(_that.memberId,_that.orgId,_that.homeBranchId,_that.fullName,_that.memberCode,_that.phone,_that.memberStatus,_that.cardUid,_that.cardSince,_that.cardNo,_that.cardNoText,_that.cardKind);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _CardHolder implements CardHolder {
  const _CardHolder({required this.memberId, required this.orgId, required this.homeBranchId, required this.fullName, required this.memberCode, required this.phone, required this.memberStatus, this.cardUid, this.cardSince, this.cardNo, this.cardNoText, required this.cardKind});
  factory _CardHolder.fromJson(Map<String, dynamic> json) => _$CardHolderFromJson(json);

@override final  String memberId;
@override final  String orgId;
@override final  String homeBranchId;
@override final  String fullName;
@override final  String memberCode;
@override final  String phone;
@override final  MemberStatus memberStatus;
/// The live card's chip. Null for [CardHolderKind.none].
@override final  String? cardUid;
@override final  DateTime? cardSince;
/// The printed number, for [CardHolderKind.printed] only.
@override final  int? cardNo;
@override final  String? cardNoText;
@override final  CardHolderKind cardKind;

/// Create a copy of CardHolder
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardHolderCopyWith<_CardHolder> get copyWith => __$CardHolderCopyWithImpl<_CardHolder>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CardHolderToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardHolder&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.homeBranchId, homeBranchId) || other.homeBranchId == homeBranchId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.memberCode, memberCode) || other.memberCode == memberCode)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.memberStatus, memberStatus) || other.memberStatus == memberStatus)&&(identical(other.cardUid, cardUid) || other.cardUid == cardUid)&&(identical(other.cardSince, cardSince) || other.cardSince == cardSince)&&(identical(other.cardNo, cardNo) || other.cardNo == cardNo)&&(identical(other.cardNoText, cardNoText) || other.cardNoText == cardNoText)&&(identical(other.cardKind, cardKind) || other.cardKind == cardKind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,orgId,homeBranchId,fullName,memberCode,phone,memberStatus,cardUid,cardSince,cardNo,cardNoText,cardKind);

@override
String toString() {
  return 'CardHolder(memberId: $memberId, orgId: $orgId, homeBranchId: $homeBranchId, fullName: $fullName, memberCode: $memberCode, phone: $phone, memberStatus: $memberStatus, cardUid: $cardUid, cardSince: $cardSince, cardNo: $cardNo, cardNoText: $cardNoText, cardKind: $cardKind)';
}


}

/// @nodoc
abstract mixin class _$CardHolderCopyWith<$Res> implements $CardHolderCopyWith<$Res> {
  factory _$CardHolderCopyWith(_CardHolder value, $Res Function(_CardHolder) _then) = __$CardHolderCopyWithImpl;
@override @useResult
$Res call({
 String memberId, String orgId, String homeBranchId, String fullName, String memberCode, String phone, MemberStatus memberStatus, String? cardUid, DateTime? cardSince, int? cardNo, String? cardNoText, CardHolderKind cardKind
});




}
/// @nodoc
class __$CardHolderCopyWithImpl<$Res>
    implements _$CardHolderCopyWith<$Res> {
  __$CardHolderCopyWithImpl(this._self, this._then);

  final _CardHolder _self;
  final $Res Function(_CardHolder) _then;

/// Create a copy of CardHolder
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? orgId = null,Object? homeBranchId = null,Object? fullName = null,Object? memberCode = null,Object? phone = null,Object? memberStatus = null,Object? cardUid = freezed,Object? cardSince = freezed,Object? cardNo = freezed,Object? cardNoText = freezed,Object? cardKind = null,}) {
  return _then(_CardHolder(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,homeBranchId: null == homeBranchId ? _self.homeBranchId : homeBranchId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,memberCode: null == memberCode ? _self.memberCode : memberCode // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,memberStatus: null == memberStatus ? _self.memberStatus : memberStatus // ignore: cast_nullable_to_non_nullable
as MemberStatus,cardUid: freezed == cardUid ? _self.cardUid : cardUid // ignore: cast_nullable_to_non_nullable
as String?,cardSince: freezed == cardSince ? _self.cardSince : cardSince // ignore: cast_nullable_to_non_nullable
as DateTime?,cardNo: freezed == cardNo ? _self.cardNo : cardNo // ignore: cast_nullable_to_non_nullable
as int?,cardNoText: freezed == cardNoText ? _self.cardNoText : cardNoText // ignore: cast_nullable_to_non_nullable
as String?,cardKind: null == cardKind ? _self.cardKind : cardKind // ignore: cast_nullable_to_non_nullable
as CardHolderKind,
  ));
}


}

// dart format on
