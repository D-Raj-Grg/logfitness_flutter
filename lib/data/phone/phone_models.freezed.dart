// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'phone_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PhoneConversation {

/// The thread key. A Nepali mobile as 98XXXXXXXX, or -- for a sender the
/// SIM could not read as a number -- a short code or a sender name that
/// starts with a letter.
 String get msisdn; String? get memberId; String? get memberName; String? get visitorId; String? get visitorName; DateTime get lastAt;/// The first 160 characters of the last message; the RPC truncates.
 String get lastBody; PhoneDirection get lastDir; String? get lastStatus;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PhoneDeliveryStatus? get lastDelivery;/// Inbound messages nobody has opened yet.
 int get unread;
/// Create a copy of PhoneConversation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneConversationCopyWith<PhoneConversation> get copyWith => _$PhoneConversationCopyWithImpl<PhoneConversation>(this as PhoneConversation, _$identity);

  /// Serializes this PhoneConversation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneConversation&&(identical(other.msisdn, msisdn) || other.msisdn == msisdn)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.visitorId, visitorId) || other.visitorId == visitorId)&&(identical(other.visitorName, visitorName) || other.visitorName == visitorName)&&(identical(other.lastAt, lastAt) || other.lastAt == lastAt)&&(identical(other.lastBody, lastBody) || other.lastBody == lastBody)&&(identical(other.lastDir, lastDir) || other.lastDir == lastDir)&&(identical(other.lastStatus, lastStatus) || other.lastStatus == lastStatus)&&(identical(other.lastDelivery, lastDelivery) || other.lastDelivery == lastDelivery)&&(identical(other.unread, unread) || other.unread == unread));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,msisdn,memberId,memberName,visitorId,visitorName,lastAt,lastBody,lastDir,lastStatus,lastDelivery,unread);

@override
String toString() {
  return 'PhoneConversation(msisdn: $msisdn, memberId: $memberId, memberName: $memberName, visitorId: $visitorId, visitorName: $visitorName, lastAt: $lastAt, lastBody: $lastBody, lastDir: $lastDir, lastStatus: $lastStatus, lastDelivery: $lastDelivery, unread: $unread)';
}


}

/// @nodoc
abstract mixin class $PhoneConversationCopyWith<$Res>  {
  factory $PhoneConversationCopyWith(PhoneConversation value, $Res Function(PhoneConversation) _then) = _$PhoneConversationCopyWithImpl;
@useResult
$Res call({
 String msisdn, String? memberId, String? memberName, String? visitorId, String? visitorName, DateTime lastAt, String lastBody, PhoneDirection lastDir, String? lastStatus,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PhoneDeliveryStatus? lastDelivery, int unread
});




}
/// @nodoc
class _$PhoneConversationCopyWithImpl<$Res>
    implements $PhoneConversationCopyWith<$Res> {
  _$PhoneConversationCopyWithImpl(this._self, this._then);

  final PhoneConversation _self;
  final $Res Function(PhoneConversation) _then;

/// Create a copy of PhoneConversation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? msisdn = null,Object? memberId = freezed,Object? memberName = freezed,Object? visitorId = freezed,Object? visitorName = freezed,Object? lastAt = null,Object? lastBody = null,Object? lastDir = null,Object? lastStatus = freezed,Object? lastDelivery = freezed,Object? unread = null,}) {
  return _then(_self.copyWith(
msisdn: null == msisdn ? _self.msisdn : msisdn // ignore: cast_nullable_to_non_nullable
as String,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,visitorId: freezed == visitorId ? _self.visitorId : visitorId // ignore: cast_nullable_to_non_nullable
as String?,visitorName: freezed == visitorName ? _self.visitorName : visitorName // ignore: cast_nullable_to_non_nullable
as String?,lastAt: null == lastAt ? _self.lastAt : lastAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastBody: null == lastBody ? _self.lastBody : lastBody // ignore: cast_nullable_to_non_nullable
as String,lastDir: null == lastDir ? _self.lastDir : lastDir // ignore: cast_nullable_to_non_nullable
as PhoneDirection,lastStatus: freezed == lastStatus ? _self.lastStatus : lastStatus // ignore: cast_nullable_to_non_nullable
as String?,lastDelivery: freezed == lastDelivery ? _self.lastDelivery : lastDelivery // ignore: cast_nullable_to_non_nullable
as PhoneDeliveryStatus?,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PhoneConversation].
extension PhoneConversationPatterns on PhoneConversation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhoneConversation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhoneConversation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhoneConversation value)  $default,){
final _that = this;
switch (_that) {
case _PhoneConversation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhoneConversation value)?  $default,){
final _that = this;
switch (_that) {
case _PhoneConversation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String msisdn,  String? memberId,  String? memberName,  String? visitorId,  String? visitorName,  DateTime lastAt,  String lastBody,  PhoneDirection lastDir,  String? lastStatus, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneDeliveryStatus? lastDelivery,  int unread)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PhoneConversation() when $default != null:
return $default(_that.msisdn,_that.memberId,_that.memberName,_that.visitorId,_that.visitorName,_that.lastAt,_that.lastBody,_that.lastDir,_that.lastStatus,_that.lastDelivery,_that.unread);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String msisdn,  String? memberId,  String? memberName,  String? visitorId,  String? visitorName,  DateTime lastAt,  String lastBody,  PhoneDirection lastDir,  String? lastStatus, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneDeliveryStatus? lastDelivery,  int unread)  $default,) {final _that = this;
switch (_that) {
case _PhoneConversation():
return $default(_that.msisdn,_that.memberId,_that.memberName,_that.visitorId,_that.visitorName,_that.lastAt,_that.lastBody,_that.lastDir,_that.lastStatus,_that.lastDelivery,_that.unread);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String msisdn,  String? memberId,  String? memberName,  String? visitorId,  String? visitorName,  DateTime lastAt,  String lastBody,  PhoneDirection lastDir,  String? lastStatus, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneDeliveryStatus? lastDelivery,  int unread)?  $default,) {final _that = this;
switch (_that) {
case _PhoneConversation() when $default != null:
return $default(_that.msisdn,_that.memberId,_that.memberName,_that.visitorId,_that.visitorName,_that.lastAt,_that.lastBody,_that.lastDir,_that.lastStatus,_that.lastDelivery,_that.unread);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PhoneConversation extends PhoneConversation {
  const _PhoneConversation({required this.msisdn, this.memberId, this.memberName, this.visitorId, this.visitorName, required this.lastAt, required this.lastBody, required this.lastDir, this.lastStatus, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.lastDelivery, required this.unread}): super._();
  factory _PhoneConversation.fromJson(Map<String, dynamic> json) => _$PhoneConversationFromJson(json);

/// The thread key. A Nepali mobile as 98XXXXXXXX, or -- for a sender the
/// SIM could not read as a number -- a short code or a sender name that
/// starts with a letter.
@override final  String msisdn;
@override final  String? memberId;
@override final  String? memberName;
@override final  String? visitorId;
@override final  String? visitorName;
@override final  DateTime lastAt;
/// The first 160 characters of the last message; the RPC truncates.
@override final  String lastBody;
@override final  PhoneDirection lastDir;
@override final  String? lastStatus;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  PhoneDeliveryStatus? lastDelivery;
/// Inbound messages nobody has opened yet.
@override final  int unread;

/// Create a copy of PhoneConversation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhoneConversationCopyWith<_PhoneConversation> get copyWith => __$PhoneConversationCopyWithImpl<_PhoneConversation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneConversationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PhoneConversation&&(identical(other.msisdn, msisdn) || other.msisdn == msisdn)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.visitorId, visitorId) || other.visitorId == visitorId)&&(identical(other.visitorName, visitorName) || other.visitorName == visitorName)&&(identical(other.lastAt, lastAt) || other.lastAt == lastAt)&&(identical(other.lastBody, lastBody) || other.lastBody == lastBody)&&(identical(other.lastDir, lastDir) || other.lastDir == lastDir)&&(identical(other.lastStatus, lastStatus) || other.lastStatus == lastStatus)&&(identical(other.lastDelivery, lastDelivery) || other.lastDelivery == lastDelivery)&&(identical(other.unread, unread) || other.unread == unread));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,msisdn,memberId,memberName,visitorId,visitorName,lastAt,lastBody,lastDir,lastStatus,lastDelivery,unread);

@override
String toString() {
  return 'PhoneConversation(msisdn: $msisdn, memberId: $memberId, memberName: $memberName, visitorId: $visitorId, visitorName: $visitorName, lastAt: $lastAt, lastBody: $lastBody, lastDir: $lastDir, lastStatus: $lastStatus, lastDelivery: $lastDelivery, unread: $unread)';
}


}

/// @nodoc
abstract mixin class _$PhoneConversationCopyWith<$Res> implements $PhoneConversationCopyWith<$Res> {
  factory _$PhoneConversationCopyWith(_PhoneConversation value, $Res Function(_PhoneConversation) _then) = __$PhoneConversationCopyWithImpl;
@override @useResult
$Res call({
 String msisdn, String? memberId, String? memberName, String? visitorId, String? visitorName, DateTime lastAt, String lastBody, PhoneDirection lastDir, String? lastStatus,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PhoneDeliveryStatus? lastDelivery, int unread
});




}
/// @nodoc
class __$PhoneConversationCopyWithImpl<$Res>
    implements _$PhoneConversationCopyWith<$Res> {
  __$PhoneConversationCopyWithImpl(this._self, this._then);

  final _PhoneConversation _self;
  final $Res Function(_PhoneConversation) _then;

/// Create a copy of PhoneConversation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? msisdn = null,Object? memberId = freezed,Object? memberName = freezed,Object? visitorId = freezed,Object? visitorName = freezed,Object? lastAt = null,Object? lastBody = null,Object? lastDir = null,Object? lastStatus = freezed,Object? lastDelivery = freezed,Object? unread = null,}) {
  return _then(_PhoneConversation(
msisdn: null == msisdn ? _self.msisdn : msisdn // ignore: cast_nullable_to_non_nullable
as String,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,visitorId: freezed == visitorId ? _self.visitorId : visitorId // ignore: cast_nullable_to_non_nullable
as String?,visitorName: freezed == visitorName ? _self.visitorName : visitorName // ignore: cast_nullable_to_non_nullable
as String?,lastAt: null == lastAt ? _self.lastAt : lastAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastBody: null == lastBody ? _self.lastBody : lastBody // ignore: cast_nullable_to_non_nullable
as String,lastDir: null == lastDir ? _self.lastDir : lastDir // ignore: cast_nullable_to_non_nullable
as PhoneDirection,lastStatus: freezed == lastStatus ? _self.lastStatus : lastStatus // ignore: cast_nullable_to_non_nullable
as String?,lastDelivery: freezed == lastDelivery ? _self.lastDelivery : lastDelivery // ignore: cast_nullable_to_non_nullable
as PhoneDeliveryStatus?,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

PhoneMessage _$PhoneMessageFromJson(
  Map<String, dynamic> json
) {
        switch (json['dir']) {
                  case 'in':
          return PhoneInboundMessage.fromJson(
            json
          );
                case 'out':
          return PhoneOutboundMessage.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'dir',
  'PhoneMessage',
  'Invalid union type "${json['dir']}"!'
);
        }
      
}

/// @nodoc
mixin _$PhoneMessage {

 String get id; String get body;/// When it was written (`created_at`), which is what orders the thread.
 DateTime get at;
/// Create a copy of PhoneMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneMessageCopyWith<PhoneMessage> get copyWith => _$PhoneMessageCopyWithImpl<PhoneMessage>(this as PhoneMessage, _$identity);

  /// Serializes this PhoneMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.body, body) || other.body == body)&&(identical(other.at, at) || other.at == at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,body,at);

@override
String toString() {
  return 'PhoneMessage(id: $id, body: $body, at: $at)';
}


}

/// @nodoc
abstract mixin class $PhoneMessageCopyWith<$Res>  {
  factory $PhoneMessageCopyWith(PhoneMessage value, $Res Function(PhoneMessage) _then) = _$PhoneMessageCopyWithImpl;
@useResult
$Res call({
 String id, String body, DateTime at
});




}
/// @nodoc
class _$PhoneMessageCopyWithImpl<$Res>
    implements $PhoneMessageCopyWith<$Res> {
  _$PhoneMessageCopyWithImpl(this._self, this._then);

  final PhoneMessage _self;
  final $Res Function(PhoneMessage) _then;

/// Create a copy of PhoneMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? body = null,Object? at = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [PhoneMessage].
extension PhoneMessagePatterns on PhoneMessage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( PhoneInboundMessage value)?  inbound,TResult Function( PhoneOutboundMessage value)?  outbound,required TResult orElse(),}){
final _that = this;
switch (_that) {
case PhoneInboundMessage() when inbound != null:
return inbound(_that);case PhoneOutboundMessage() when outbound != null:
return outbound(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( PhoneInboundMessage value)  inbound,required TResult Function( PhoneOutboundMessage value)  outbound,}){
final _that = this;
switch (_that) {
case PhoneInboundMessage():
return inbound(_that);case PhoneOutboundMessage():
return outbound(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( PhoneInboundMessage value)?  inbound,TResult? Function( PhoneOutboundMessage value)?  outbound,}){
final _that = this;
switch (_that) {
case PhoneInboundMessage() when inbound != null:
return inbound(_that);case PhoneOutboundMessage() when outbound != null:
return outbound(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String id,  String body,  DateTime at,  int parts, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneKeyword? keyword,  bool read)?  inbound,TResult Function( String id,  String body,  DateTime at,  DateTime? sentAt,  NotificationStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneDeliveryStatus? deliveryStatus,  DateTime? deliveredAt,  String? route,  String? provider, @JsonKey(unknownEnumValue: NotificationEvent.unknown)  NotificationEvent event,  String? lastError)?  outbound,required TResult orElse(),}) {final _that = this;
switch (_that) {
case PhoneInboundMessage() when inbound != null:
return inbound(_that.id,_that.body,_that.at,_that.parts,_that.keyword,_that.read);case PhoneOutboundMessage() when outbound != null:
return outbound(_that.id,_that.body,_that.at,_that.sentAt,_that.status,_that.deliveryStatus,_that.deliveredAt,_that.route,_that.provider,_that.event,_that.lastError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String id,  String body,  DateTime at,  int parts, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneKeyword? keyword,  bool read)  inbound,required TResult Function( String id,  String body,  DateTime at,  DateTime? sentAt,  NotificationStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneDeliveryStatus? deliveryStatus,  DateTime? deliveredAt,  String? route,  String? provider, @JsonKey(unknownEnumValue: NotificationEvent.unknown)  NotificationEvent event,  String? lastError)  outbound,}) {final _that = this;
switch (_that) {
case PhoneInboundMessage():
return inbound(_that.id,_that.body,_that.at,_that.parts,_that.keyword,_that.read);case PhoneOutboundMessage():
return outbound(_that.id,_that.body,_that.at,_that.sentAt,_that.status,_that.deliveryStatus,_that.deliveredAt,_that.route,_that.provider,_that.event,_that.lastError);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String id,  String body,  DateTime at,  int parts, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneKeyword? keyword,  bool read)?  inbound,TResult? Function( String id,  String body,  DateTime at,  DateTime? sentAt,  NotificationStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PhoneDeliveryStatus? deliveryStatus,  DateTime? deliveredAt,  String? route,  String? provider, @JsonKey(unknownEnumValue: NotificationEvent.unknown)  NotificationEvent event,  String? lastError)?  outbound,}) {final _that = this;
switch (_that) {
case PhoneInboundMessage() when inbound != null:
return inbound(_that.id,_that.body,_that.at,_that.parts,_that.keyword,_that.read);case PhoneOutboundMessage() when outbound != null:
return outbound(_that.id,_that.body,_that.at,_that.sentAt,_that.status,_that.deliveryStatus,_that.deliveredAt,_that.route,_that.provider,_that.event,_that.lastError);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class PhoneInboundMessage implements PhoneMessage {
  const PhoneInboundMessage({required this.id, required this.body, required this.at, required this.parts, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.keyword, required this.read, final  String? $type}): $type = $type ?? 'in';
  factory PhoneInboundMessage.fromJson(Map<String, dynamic> json) => _$PhoneInboundMessageFromJson(json);

@override final  String id;
@override final  String body;
@override final  DateTime at;
/// SMS parts it arrived in.
 final  int parts;
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  PhoneKeyword? keyword;
 final  bool read;

@JsonKey(name: 'dir')
final String $type;


/// Create a copy of PhoneMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneInboundMessageCopyWith<PhoneInboundMessage> get copyWith => _$PhoneInboundMessageCopyWithImpl<PhoneInboundMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneInboundMessageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneInboundMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.body, body) || other.body == body)&&(identical(other.at, at) || other.at == at)&&(identical(other.parts, parts) || other.parts == parts)&&(identical(other.keyword, keyword) || other.keyword == keyword)&&(identical(other.read, read) || other.read == read));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,body,at,parts,keyword,read);

@override
String toString() {
  return 'PhoneMessage.inbound(id: $id, body: $body, at: $at, parts: $parts, keyword: $keyword, read: $read)';
}


}

/// @nodoc
abstract mixin class $PhoneInboundMessageCopyWith<$Res> implements $PhoneMessageCopyWith<$Res> {
  factory $PhoneInboundMessageCopyWith(PhoneInboundMessage value, $Res Function(PhoneInboundMessage) _then) = _$PhoneInboundMessageCopyWithImpl;
@override @useResult
$Res call({
 String id, String body, DateTime at, int parts,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PhoneKeyword? keyword, bool read
});




}
/// @nodoc
class _$PhoneInboundMessageCopyWithImpl<$Res>
    implements $PhoneInboundMessageCopyWith<$Res> {
  _$PhoneInboundMessageCopyWithImpl(this._self, this._then);

  final PhoneInboundMessage _self;
  final $Res Function(PhoneInboundMessage) _then;

/// Create a copy of PhoneMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? body = null,Object? at = null,Object? parts = null,Object? keyword = freezed,Object? read = null,}) {
  return _then(PhoneInboundMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,parts: null == parts ? _self.parts : parts // ignore: cast_nullable_to_non_nullable
as int,keyword: freezed == keyword ? _self.keyword : keyword // ignore: cast_nullable_to_non_nullable
as PhoneKeyword?,read: null == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class PhoneOutboundMessage implements PhoneMessage {
  const PhoneOutboundMessage({required this.id, required this.body, required this.at, this.sentAt, required this.status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.deliveryStatus, this.deliveredAt, this.route, this.provider, @JsonKey(unknownEnumValue: NotificationEvent.unknown) required this.event, this.lastError, final  String? $type}): $type = $type ?? 'out';
  factory PhoneOutboundMessage.fromJson(Map<String, dynamic> json) => _$PhoneOutboundMessageFromJson(json);

@override final  String id;
@override final  String body;
/// When it was written (`created_at`), which is what orders the thread.
@override final  DateTime at;
 final  DateTime? sentAt;
 final  NotificationStatus status;
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  PhoneDeliveryStatus? deliveryStatus;
 final  DateTime? deliveredAt;
/// `sim` or `gateway`; null until a route was chosen.
 final  String? route;
 final  String? provider;
/// Why it was sent. A reason a newer server knows reads as `unknown`.
@JsonKey(unknownEnumValue: NotificationEvent.unknown) final  NotificationEvent event;
 final  String? lastError;

@JsonKey(name: 'dir')
final String $type;


/// Create a copy of PhoneMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneOutboundMessageCopyWith<PhoneOutboundMessage> get copyWith => _$PhoneOutboundMessageCopyWithImpl<PhoneOutboundMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneOutboundMessageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneOutboundMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.body, body) || other.body == body)&&(identical(other.at, at) || other.at == at)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.deliveryStatus, deliveryStatus) || other.deliveryStatus == deliveryStatus)&&(identical(other.deliveredAt, deliveredAt) || other.deliveredAt == deliveredAt)&&(identical(other.route, route) || other.route == route)&&(identical(other.provider, provider) || other.provider == provider)&&(identical(other.event, event) || other.event == event)&&(identical(other.lastError, lastError) || other.lastError == lastError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,body,at,sentAt,status,deliveryStatus,deliveredAt,route,provider,event,lastError);

@override
String toString() {
  return 'PhoneMessage.outbound(id: $id, body: $body, at: $at, sentAt: $sentAt, status: $status, deliveryStatus: $deliveryStatus, deliveredAt: $deliveredAt, route: $route, provider: $provider, event: $event, lastError: $lastError)';
}


}

/// @nodoc
abstract mixin class $PhoneOutboundMessageCopyWith<$Res> implements $PhoneMessageCopyWith<$Res> {
  factory $PhoneOutboundMessageCopyWith(PhoneOutboundMessage value, $Res Function(PhoneOutboundMessage) _then) = _$PhoneOutboundMessageCopyWithImpl;
@override @useResult
$Res call({
 String id, String body, DateTime at, DateTime? sentAt, NotificationStatus status,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PhoneDeliveryStatus? deliveryStatus, DateTime? deliveredAt, String? route, String? provider,@JsonKey(unknownEnumValue: NotificationEvent.unknown) NotificationEvent event, String? lastError
});




}
/// @nodoc
class _$PhoneOutboundMessageCopyWithImpl<$Res>
    implements $PhoneOutboundMessageCopyWith<$Res> {
  _$PhoneOutboundMessageCopyWithImpl(this._self, this._then);

  final PhoneOutboundMessage _self;
  final $Res Function(PhoneOutboundMessage) _then;

/// Create a copy of PhoneMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? body = null,Object? at = null,Object? sentAt = freezed,Object? status = null,Object? deliveryStatus = freezed,Object? deliveredAt = freezed,Object? route = freezed,Object? provider = freezed,Object? event = null,Object? lastError = freezed,}) {
  return _then(PhoneOutboundMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as NotificationStatus,deliveryStatus: freezed == deliveryStatus ? _self.deliveryStatus : deliveryStatus // ignore: cast_nullable_to_non_nullable
as PhoneDeliveryStatus?,deliveredAt: freezed == deliveredAt ? _self.deliveredAt : deliveredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,route: freezed == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String?,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,event: null == event ? _self.event : event // ignore: cast_nullable_to_non_nullable
as NotificationEvent,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PhoneThreadMember {

 String get id; String get name; String? get code;
/// Create a copy of PhoneThreadMember
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneThreadMemberCopyWith<PhoneThreadMember> get copyWith => _$PhoneThreadMemberCopyWithImpl<PhoneThreadMember>(this as PhoneThreadMember, _$identity);

  /// Serializes this PhoneThreadMember to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneThreadMember&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,code);

@override
String toString() {
  return 'PhoneThreadMember(id: $id, name: $name, code: $code)';
}


}

/// @nodoc
abstract mixin class $PhoneThreadMemberCopyWith<$Res>  {
  factory $PhoneThreadMemberCopyWith(PhoneThreadMember value, $Res Function(PhoneThreadMember) _then) = _$PhoneThreadMemberCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? code
});




}
/// @nodoc
class _$PhoneThreadMemberCopyWithImpl<$Res>
    implements $PhoneThreadMemberCopyWith<$Res> {
  _$PhoneThreadMemberCopyWithImpl(this._self, this._then);

  final PhoneThreadMember _self;
  final $Res Function(PhoneThreadMember) _then;

/// Create a copy of PhoneThreadMember
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? code = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PhoneThreadMember].
extension PhoneThreadMemberPatterns on PhoneThreadMember {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhoneThreadMember value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhoneThreadMember() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhoneThreadMember value)  $default,){
final _that = this;
switch (_that) {
case _PhoneThreadMember():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhoneThreadMember value)?  $default,){
final _that = this;
switch (_that) {
case _PhoneThreadMember() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? code)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PhoneThreadMember() when $default != null:
return $default(_that.id,_that.name,_that.code);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? code)  $default,) {final _that = this;
switch (_that) {
case _PhoneThreadMember():
return $default(_that.id,_that.name,_that.code);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? code)?  $default,) {final _that = this;
switch (_that) {
case _PhoneThreadMember() when $default != null:
return $default(_that.id,_that.name,_that.code);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PhoneThreadMember implements PhoneThreadMember {
  const _PhoneThreadMember({required this.id, required this.name, this.code});
  factory _PhoneThreadMember.fromJson(Map<String, dynamic> json) => _$PhoneThreadMemberFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? code;

/// Create a copy of PhoneThreadMember
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhoneThreadMemberCopyWith<_PhoneThreadMember> get copyWith => __$PhoneThreadMemberCopyWithImpl<_PhoneThreadMember>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneThreadMemberToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PhoneThreadMember&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,code);

@override
String toString() {
  return 'PhoneThreadMember(id: $id, name: $name, code: $code)';
}


}

/// @nodoc
abstract mixin class _$PhoneThreadMemberCopyWith<$Res> implements $PhoneThreadMemberCopyWith<$Res> {
  factory _$PhoneThreadMemberCopyWith(_PhoneThreadMember value, $Res Function(_PhoneThreadMember) _then) = __$PhoneThreadMemberCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? code
});




}
/// @nodoc
class __$PhoneThreadMemberCopyWithImpl<$Res>
    implements _$PhoneThreadMemberCopyWith<$Res> {
  __$PhoneThreadMemberCopyWithImpl(this._self, this._then);

  final _PhoneThreadMember _self;
  final $Res Function(_PhoneThreadMember) _then;

/// Create a copy of PhoneThreadMember
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? code = freezed,}) {
  return _then(_PhoneThreadMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PhoneThreadVisitor {

 String get id; String get name;
/// Create a copy of PhoneThreadVisitor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneThreadVisitorCopyWith<PhoneThreadVisitor> get copyWith => _$PhoneThreadVisitorCopyWithImpl<PhoneThreadVisitor>(this as PhoneThreadVisitor, _$identity);

  /// Serializes this PhoneThreadVisitor to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneThreadVisitor&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name);

@override
String toString() {
  return 'PhoneThreadVisitor(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class $PhoneThreadVisitorCopyWith<$Res>  {
  factory $PhoneThreadVisitorCopyWith(PhoneThreadVisitor value, $Res Function(PhoneThreadVisitor) _then) = _$PhoneThreadVisitorCopyWithImpl;
@useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class _$PhoneThreadVisitorCopyWithImpl<$Res>
    implements $PhoneThreadVisitorCopyWith<$Res> {
  _$PhoneThreadVisitorCopyWithImpl(this._self, this._then);

  final PhoneThreadVisitor _self;
  final $Res Function(PhoneThreadVisitor) _then;

/// Create a copy of PhoneThreadVisitor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PhoneThreadVisitor].
extension PhoneThreadVisitorPatterns on PhoneThreadVisitor {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhoneThreadVisitor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhoneThreadVisitor() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhoneThreadVisitor value)  $default,){
final _that = this;
switch (_that) {
case _PhoneThreadVisitor():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhoneThreadVisitor value)?  $default,){
final _that = this;
switch (_that) {
case _PhoneThreadVisitor() when $default != null:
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
case _PhoneThreadVisitor() when $default != null:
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
case _PhoneThreadVisitor():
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
case _PhoneThreadVisitor() when $default != null:
return $default(_that.id,_that.name);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PhoneThreadVisitor implements PhoneThreadVisitor {
  const _PhoneThreadVisitor({required this.id, required this.name});
  factory _PhoneThreadVisitor.fromJson(Map<String, dynamic> json) => _$PhoneThreadVisitorFromJson(json);

@override final  String id;
@override final  String name;

/// Create a copy of PhoneThreadVisitor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhoneThreadVisitorCopyWith<_PhoneThreadVisitor> get copyWith => __$PhoneThreadVisitorCopyWithImpl<_PhoneThreadVisitor>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneThreadVisitorToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PhoneThreadVisitor&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name);

@override
String toString() {
  return 'PhoneThreadVisitor(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class _$PhoneThreadVisitorCopyWith<$Res> implements $PhoneThreadVisitorCopyWith<$Res> {
  factory _$PhoneThreadVisitorCopyWith(_PhoneThreadVisitor value, $Res Function(_PhoneThreadVisitor) _then) = __$PhoneThreadVisitorCopyWithImpl;
@override @useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class __$PhoneThreadVisitorCopyWithImpl<$Res>
    implements _$PhoneThreadVisitorCopyWith<$Res> {
  __$PhoneThreadVisitorCopyWithImpl(this._self, this._then);

  final _PhoneThreadVisitor _self;
  final $Res Function(_PhoneThreadVisitor) _then;

/// Create a copy of PhoneThreadVisitor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,}) {
  return _then(_PhoneThreadVisitor(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PhoneThread {

 String get msisdn; PhoneThreadMember? get member; PhoneThreadVisitor? get visitor;/// Texted STOP, or was added by the owner: no offers, reminders still go.
 bool get optedOut; List<PhoneMessage> get messages;
/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneThreadCopyWith<PhoneThread> get copyWith => _$PhoneThreadCopyWithImpl<PhoneThread>(this as PhoneThread, _$identity);

  /// Serializes this PhoneThread to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneThread&&(identical(other.msisdn, msisdn) || other.msisdn == msisdn)&&(identical(other.member, member) || other.member == member)&&(identical(other.visitor, visitor) || other.visitor == visitor)&&(identical(other.optedOut, optedOut) || other.optedOut == optedOut)&&const DeepCollectionEquality().equals(other.messages, messages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,msisdn,member,visitor,optedOut,const DeepCollectionEquality().hash(messages));

@override
String toString() {
  return 'PhoneThread(msisdn: $msisdn, member: $member, visitor: $visitor, optedOut: $optedOut, messages: $messages)';
}


}

/// @nodoc
abstract mixin class $PhoneThreadCopyWith<$Res>  {
  factory $PhoneThreadCopyWith(PhoneThread value, $Res Function(PhoneThread) _then) = _$PhoneThreadCopyWithImpl;
@useResult
$Res call({
 String msisdn, PhoneThreadMember? member, PhoneThreadVisitor? visitor, bool optedOut, List<PhoneMessage> messages
});


$PhoneThreadMemberCopyWith<$Res>? get member;$PhoneThreadVisitorCopyWith<$Res>? get visitor;

}
/// @nodoc
class _$PhoneThreadCopyWithImpl<$Res>
    implements $PhoneThreadCopyWith<$Res> {
  _$PhoneThreadCopyWithImpl(this._self, this._then);

  final PhoneThread _self;
  final $Res Function(PhoneThread) _then;

/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? msisdn = null,Object? member = freezed,Object? visitor = freezed,Object? optedOut = null,Object? messages = null,}) {
  return _then(_self.copyWith(
msisdn: null == msisdn ? _self.msisdn : msisdn // ignore: cast_nullable_to_non_nullable
as String,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as PhoneThreadMember?,visitor: freezed == visitor ? _self.visitor : visitor // ignore: cast_nullable_to_non_nullable
as PhoneThreadVisitor?,optedOut: null == optedOut ? _self.optedOut : optedOut // ignore: cast_nullable_to_non_nullable
as bool,messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<PhoneMessage>,
  ));
}
/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PhoneThreadMemberCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $PhoneThreadMemberCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PhoneThreadVisitorCopyWith<$Res>? get visitor {
    if (_self.visitor == null) {
    return null;
  }

  return $PhoneThreadVisitorCopyWith<$Res>(_self.visitor!, (value) {
    return _then(_self.copyWith(visitor: value));
  });
}
}


/// Adds pattern-matching-related methods to [PhoneThread].
extension PhoneThreadPatterns on PhoneThread {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhoneThread value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhoneThread() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhoneThread value)  $default,){
final _that = this;
switch (_that) {
case _PhoneThread():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhoneThread value)?  $default,){
final _that = this;
switch (_that) {
case _PhoneThread() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String msisdn,  PhoneThreadMember? member,  PhoneThreadVisitor? visitor,  bool optedOut,  List<PhoneMessage> messages)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PhoneThread() when $default != null:
return $default(_that.msisdn,_that.member,_that.visitor,_that.optedOut,_that.messages);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String msisdn,  PhoneThreadMember? member,  PhoneThreadVisitor? visitor,  bool optedOut,  List<PhoneMessage> messages)  $default,) {final _that = this;
switch (_that) {
case _PhoneThread():
return $default(_that.msisdn,_that.member,_that.visitor,_that.optedOut,_that.messages);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String msisdn,  PhoneThreadMember? member,  PhoneThreadVisitor? visitor,  bool optedOut,  List<PhoneMessage> messages)?  $default,) {final _that = this;
switch (_that) {
case _PhoneThread() when $default != null:
return $default(_that.msisdn,_that.member,_that.visitor,_that.optedOut,_that.messages);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PhoneThread extends PhoneThread {
  const _PhoneThread({required this.msisdn, this.member, this.visitor, required this.optedOut, required final  List<PhoneMessage> messages}): _messages = messages,super._();
  factory _PhoneThread.fromJson(Map<String, dynamic> json) => _$PhoneThreadFromJson(json);

@override final  String msisdn;
@override final  PhoneThreadMember? member;
@override final  PhoneThreadVisitor? visitor;
/// Texted STOP, or was added by the owner: no offers, reminders still go.
@override final  bool optedOut;
 final  List<PhoneMessage> _messages;
@override List<PhoneMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}


/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhoneThreadCopyWith<_PhoneThread> get copyWith => __$PhoneThreadCopyWithImpl<_PhoneThread>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneThreadToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PhoneThread&&(identical(other.msisdn, msisdn) || other.msisdn == msisdn)&&(identical(other.member, member) || other.member == member)&&(identical(other.visitor, visitor) || other.visitor == visitor)&&(identical(other.optedOut, optedOut) || other.optedOut == optedOut)&&const DeepCollectionEquality().equals(other._messages, _messages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,msisdn,member,visitor,optedOut,const DeepCollectionEquality().hash(_messages));

@override
String toString() {
  return 'PhoneThread(msisdn: $msisdn, member: $member, visitor: $visitor, optedOut: $optedOut, messages: $messages)';
}


}

/// @nodoc
abstract mixin class _$PhoneThreadCopyWith<$Res> implements $PhoneThreadCopyWith<$Res> {
  factory _$PhoneThreadCopyWith(_PhoneThread value, $Res Function(_PhoneThread) _then) = __$PhoneThreadCopyWithImpl;
@override @useResult
$Res call({
 String msisdn, PhoneThreadMember? member, PhoneThreadVisitor? visitor, bool optedOut, List<PhoneMessage> messages
});


@override $PhoneThreadMemberCopyWith<$Res>? get member;@override $PhoneThreadVisitorCopyWith<$Res>? get visitor;

}
/// @nodoc
class __$PhoneThreadCopyWithImpl<$Res>
    implements _$PhoneThreadCopyWith<$Res> {
  __$PhoneThreadCopyWithImpl(this._self, this._then);

  final _PhoneThread _self;
  final $Res Function(_PhoneThread) _then;

/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? msisdn = null,Object? member = freezed,Object? visitor = freezed,Object? optedOut = null,Object? messages = null,}) {
  return _then(_PhoneThread(
msisdn: null == msisdn ? _self.msisdn : msisdn // ignore: cast_nullable_to_non_nullable
as String,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as PhoneThreadMember?,visitor: freezed == visitor ? _self.visitor : visitor // ignore: cast_nullable_to_non_nullable
as PhoneThreadVisitor?,optedOut: null == optedOut ? _self.optedOut : optedOut // ignore: cast_nullable_to_non_nullable
as bool,messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<PhoneMessage>,
  ));
}

/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PhoneThreadMemberCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $PhoneThreadMemberCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of PhoneThread
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PhoneThreadVisitorCopyWith<$Res>? get visitor {
    if (_self.visitor == null) {
    return null;
  }

  return $PhoneThreadVisitorCopyWith<$Res>(_self.visitor!, (value) {
    return _then(_self.copyWith(visitor: value));
  });
}
}


/// @nodoc
mixin _$PhoneSendResult {

 String get id; String get status; String get to;
/// Create a copy of PhoneSendResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneSendResultCopyWith<PhoneSendResult> get copyWith => _$PhoneSendResultCopyWithImpl<PhoneSendResult>(this as PhoneSendResult, _$identity);

  /// Serializes this PhoneSendResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneSendResult&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.to, to) || other.to == to));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,status,to);

@override
String toString() {
  return 'PhoneSendResult(id: $id, status: $status, to: $to)';
}


}

/// @nodoc
abstract mixin class $PhoneSendResultCopyWith<$Res>  {
  factory $PhoneSendResultCopyWith(PhoneSendResult value, $Res Function(PhoneSendResult) _then) = _$PhoneSendResultCopyWithImpl;
@useResult
$Res call({
 String id, String status, String to
});




}
/// @nodoc
class _$PhoneSendResultCopyWithImpl<$Res>
    implements $PhoneSendResultCopyWith<$Res> {
  _$PhoneSendResultCopyWithImpl(this._self, this._then);

  final PhoneSendResult _self;
  final $Res Function(PhoneSendResult) _then;

/// Create a copy of PhoneSendResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? status = null,Object? to = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,to: null == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PhoneSendResult].
extension PhoneSendResultPatterns on PhoneSendResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhoneSendResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhoneSendResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhoneSendResult value)  $default,){
final _that = this;
switch (_that) {
case _PhoneSendResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhoneSendResult value)?  $default,){
final _that = this;
switch (_that) {
case _PhoneSendResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String status,  String to)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PhoneSendResult() when $default != null:
return $default(_that.id,_that.status,_that.to);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String status,  String to)  $default,) {final _that = this;
switch (_that) {
case _PhoneSendResult():
return $default(_that.id,_that.status,_that.to);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String status,  String to)?  $default,) {final _that = this;
switch (_that) {
case _PhoneSendResult() when $default != null:
return $default(_that.id,_that.status,_that.to);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PhoneSendResult implements PhoneSendResult {
  const _PhoneSendResult({required this.id, required this.status, required this.to});
  factory _PhoneSendResult.fromJson(Map<String, dynamic> json) => _$PhoneSendResultFromJson(json);

@override final  String id;
@override final  String status;
@override final  String to;

/// Create a copy of PhoneSendResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhoneSendResultCopyWith<_PhoneSendResult> get copyWith => __$PhoneSendResultCopyWithImpl<_PhoneSendResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneSendResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PhoneSendResult&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.to, to) || other.to == to));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,status,to);

@override
String toString() {
  return 'PhoneSendResult(id: $id, status: $status, to: $to)';
}


}

/// @nodoc
abstract mixin class _$PhoneSendResultCopyWith<$Res> implements $PhoneSendResultCopyWith<$Res> {
  factory _$PhoneSendResultCopyWith(_PhoneSendResult value, $Res Function(_PhoneSendResult) _then) = __$PhoneSendResultCopyWithImpl;
@override @useResult
$Res call({
 String id, String status, String to
});




}
/// @nodoc
class __$PhoneSendResultCopyWithImpl<$Res>
    implements _$PhoneSendResultCopyWith<$Res> {
  __$PhoneSendResultCopyWithImpl(this._self, this._then);

  final _PhoneSendResult _self;
  final $Res Function(_PhoneSendResult) _then;

/// Create a copy of PhoneSendResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? status = null,Object? to = null,}) {
  return _then(_PhoneSendResult(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,to: null == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SimCall {

 String get id;/// Null for a hidden number.
 String? get fromMsisdn; String? get memberId; String? get visitorId; DateTime get startedAt; DateTime? get endedAt; int get rings;/// The number the operator sent it on to, when forwarding answered.
 String? get forwardTo;/// Null until somebody opens the Calls tab.
 DateTime? get seenAt;/// Looked up after the read, not part of the row; null when RLS hides the
/// member (another branch's, for a manager) and the number is shown instead.
 String? get memberName; String? get visitorName;
/// Create a copy of SimCall
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SimCallCopyWith<SimCall> get copyWith => _$SimCallCopyWithImpl<SimCall>(this as SimCall, _$identity);

  /// Serializes this SimCall to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SimCall&&(identical(other.id, id) || other.id == id)&&(identical(other.fromMsisdn, fromMsisdn) || other.fromMsisdn == fromMsisdn)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.visitorId, visitorId) || other.visitorId == visitorId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.rings, rings) || other.rings == rings)&&(identical(other.forwardTo, forwardTo) || other.forwardTo == forwardTo)&&(identical(other.seenAt, seenAt) || other.seenAt == seenAt)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.visitorName, visitorName) || other.visitorName == visitorName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fromMsisdn,memberId,visitorId,startedAt,endedAt,rings,forwardTo,seenAt,memberName,visitorName);

@override
String toString() {
  return 'SimCall(id: $id, fromMsisdn: $fromMsisdn, memberId: $memberId, visitorId: $visitorId, startedAt: $startedAt, endedAt: $endedAt, rings: $rings, forwardTo: $forwardTo, seenAt: $seenAt, memberName: $memberName, visitorName: $visitorName)';
}


}

/// @nodoc
abstract mixin class $SimCallCopyWith<$Res>  {
  factory $SimCallCopyWith(SimCall value, $Res Function(SimCall) _then) = _$SimCallCopyWithImpl;
@useResult
$Res call({
 String id, String? fromMsisdn, String? memberId, String? visitorId, DateTime startedAt, DateTime? endedAt, int rings, String? forwardTo, DateTime? seenAt, String? memberName, String? visitorName
});




}
/// @nodoc
class _$SimCallCopyWithImpl<$Res>
    implements $SimCallCopyWith<$Res> {
  _$SimCallCopyWithImpl(this._self, this._then);

  final SimCall _self;
  final $Res Function(SimCall) _then;

/// Create a copy of SimCall
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fromMsisdn = freezed,Object? memberId = freezed,Object? visitorId = freezed,Object? startedAt = null,Object? endedAt = freezed,Object? rings = null,Object? forwardTo = freezed,Object? seenAt = freezed,Object? memberName = freezed,Object? visitorName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fromMsisdn: freezed == fromMsisdn ? _self.fromMsisdn : fromMsisdn // ignore: cast_nullable_to_non_nullable
as String?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,visitorId: freezed == visitorId ? _self.visitorId : visitorId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rings: null == rings ? _self.rings : rings // ignore: cast_nullable_to_non_nullable
as int,forwardTo: freezed == forwardTo ? _self.forwardTo : forwardTo // ignore: cast_nullable_to_non_nullable
as String?,seenAt: freezed == seenAt ? _self.seenAt : seenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,visitorName: freezed == visitorName ? _self.visitorName : visitorName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SimCall].
extension SimCallPatterns on SimCall {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SimCall value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SimCall() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SimCall value)  $default,){
final _that = this;
switch (_that) {
case _SimCall():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SimCall value)?  $default,){
final _that = this;
switch (_that) {
case _SimCall() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? fromMsisdn,  String? memberId,  String? visitorId,  DateTime startedAt,  DateTime? endedAt,  int rings,  String? forwardTo,  DateTime? seenAt,  String? memberName,  String? visitorName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SimCall() when $default != null:
return $default(_that.id,_that.fromMsisdn,_that.memberId,_that.visitorId,_that.startedAt,_that.endedAt,_that.rings,_that.forwardTo,_that.seenAt,_that.memberName,_that.visitorName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? fromMsisdn,  String? memberId,  String? visitorId,  DateTime startedAt,  DateTime? endedAt,  int rings,  String? forwardTo,  DateTime? seenAt,  String? memberName,  String? visitorName)  $default,) {final _that = this;
switch (_that) {
case _SimCall():
return $default(_that.id,_that.fromMsisdn,_that.memberId,_that.visitorId,_that.startedAt,_that.endedAt,_that.rings,_that.forwardTo,_that.seenAt,_that.memberName,_that.visitorName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? fromMsisdn,  String? memberId,  String? visitorId,  DateTime startedAt,  DateTime? endedAt,  int rings,  String? forwardTo,  DateTime? seenAt,  String? memberName,  String? visitorName)?  $default,) {final _that = this;
switch (_that) {
case _SimCall() when $default != null:
return $default(_that.id,_that.fromMsisdn,_that.memberId,_that.visitorId,_that.startedAt,_that.endedAt,_that.rings,_that.forwardTo,_that.seenAt,_that.memberName,_that.visitorName);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _SimCall extends SimCall {
  const _SimCall({required this.id, this.fromMsisdn, this.memberId, this.visitorId, required this.startedAt, this.endedAt, required this.rings, this.forwardTo, this.seenAt, this.memberName, this.visitorName}): super._();
  factory _SimCall.fromJson(Map<String, dynamic> json) => _$SimCallFromJson(json);

@override final  String id;
/// Null for a hidden number.
@override final  String? fromMsisdn;
@override final  String? memberId;
@override final  String? visitorId;
@override final  DateTime startedAt;
@override final  DateTime? endedAt;
@override final  int rings;
/// The number the operator sent it on to, when forwarding answered.
@override final  String? forwardTo;
/// Null until somebody opens the Calls tab.
@override final  DateTime? seenAt;
/// Looked up after the read, not part of the row; null when RLS hides the
/// member (another branch's, for a manager) and the number is shown instead.
@override final  String? memberName;
@override final  String? visitorName;

/// Create a copy of SimCall
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SimCallCopyWith<_SimCall> get copyWith => __$SimCallCopyWithImpl<_SimCall>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SimCallToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SimCall&&(identical(other.id, id) || other.id == id)&&(identical(other.fromMsisdn, fromMsisdn) || other.fromMsisdn == fromMsisdn)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.visitorId, visitorId) || other.visitorId == visitorId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.rings, rings) || other.rings == rings)&&(identical(other.forwardTo, forwardTo) || other.forwardTo == forwardTo)&&(identical(other.seenAt, seenAt) || other.seenAt == seenAt)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.visitorName, visitorName) || other.visitorName == visitorName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fromMsisdn,memberId,visitorId,startedAt,endedAt,rings,forwardTo,seenAt,memberName,visitorName);

@override
String toString() {
  return 'SimCall(id: $id, fromMsisdn: $fromMsisdn, memberId: $memberId, visitorId: $visitorId, startedAt: $startedAt, endedAt: $endedAt, rings: $rings, forwardTo: $forwardTo, seenAt: $seenAt, memberName: $memberName, visitorName: $visitorName)';
}


}

/// @nodoc
abstract mixin class _$SimCallCopyWith<$Res> implements $SimCallCopyWith<$Res> {
  factory _$SimCallCopyWith(_SimCall value, $Res Function(_SimCall) _then) = __$SimCallCopyWithImpl;
@override @useResult
$Res call({
 String id, String? fromMsisdn, String? memberId, String? visitorId, DateTime startedAt, DateTime? endedAt, int rings, String? forwardTo, DateTime? seenAt, String? memberName, String? visitorName
});




}
/// @nodoc
class __$SimCallCopyWithImpl<$Res>
    implements _$SimCallCopyWith<$Res> {
  __$SimCallCopyWithImpl(this._self, this._then);

  final _SimCall _self;
  final $Res Function(_SimCall) _then;

/// Create a copy of SimCall
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fromMsisdn = freezed,Object? memberId = freezed,Object? visitorId = freezed,Object? startedAt = null,Object? endedAt = freezed,Object? rings = null,Object? forwardTo = freezed,Object? seenAt = freezed,Object? memberName = freezed,Object? visitorName = freezed,}) {
  return _then(_SimCall(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fromMsisdn: freezed == fromMsisdn ? _self.fromMsisdn : fromMsisdn // ignore: cast_nullable_to_non_nullable
as String?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,visitorId: freezed == visitorId ? _self.visitorId : visitorId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rings: null == rings ? _self.rings : rings // ignore: cast_nullable_to_non_nullable
as int,forwardTo: freezed == forwardTo ? _self.forwardTo : forwardTo // ignore: cast_nullable_to_non_nullable
as String?,seenAt: freezed == seenAt ? _self.seenAt : seenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,visitorName: freezed == visitorName ? _self.visitorName : visitorName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SmsOptOut {

 String get msisdn;/// `sms_stop` (they texted STOP) or `staff`.
 String get source; DateTime get createdAt;
/// Create a copy of SmsOptOut
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SmsOptOutCopyWith<SmsOptOut> get copyWith => _$SmsOptOutCopyWithImpl<SmsOptOut>(this as SmsOptOut, _$identity);

  /// Serializes this SmsOptOut to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SmsOptOut&&(identical(other.msisdn, msisdn) || other.msisdn == msisdn)&&(identical(other.source, source) || other.source == source)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,msisdn,source,createdAt);

@override
String toString() {
  return 'SmsOptOut(msisdn: $msisdn, source: $source, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $SmsOptOutCopyWith<$Res>  {
  factory $SmsOptOutCopyWith(SmsOptOut value, $Res Function(SmsOptOut) _then) = _$SmsOptOutCopyWithImpl;
@useResult
$Res call({
 String msisdn, String source, DateTime createdAt
});




}
/// @nodoc
class _$SmsOptOutCopyWithImpl<$Res>
    implements $SmsOptOutCopyWith<$Res> {
  _$SmsOptOutCopyWithImpl(this._self, this._then);

  final SmsOptOut _self;
  final $Res Function(SmsOptOut) _then;

/// Create a copy of SmsOptOut
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? msisdn = null,Object? source = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
msisdn: null == msisdn ? _self.msisdn : msisdn // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [SmsOptOut].
extension SmsOptOutPatterns on SmsOptOut {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SmsOptOut value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SmsOptOut() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SmsOptOut value)  $default,){
final _that = this;
switch (_that) {
case _SmsOptOut():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SmsOptOut value)?  $default,){
final _that = this;
switch (_that) {
case _SmsOptOut() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String msisdn,  String source,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SmsOptOut() when $default != null:
return $default(_that.msisdn,_that.source,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String msisdn,  String source,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _SmsOptOut():
return $default(_that.msisdn,_that.source,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String msisdn,  String source,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _SmsOptOut() when $default != null:
return $default(_that.msisdn,_that.source,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _SmsOptOut extends SmsOptOut {
  const _SmsOptOut({required this.msisdn, required this.source, required this.createdAt}): super._();
  factory _SmsOptOut.fromJson(Map<String, dynamic> json) => _$SmsOptOutFromJson(json);

@override final  String msisdn;
/// `sms_stop` (they texted STOP) or `staff`.
@override final  String source;
@override final  DateTime createdAt;

/// Create a copy of SmsOptOut
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SmsOptOutCopyWith<_SmsOptOut> get copyWith => __$SmsOptOutCopyWithImpl<_SmsOptOut>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SmsOptOutToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SmsOptOut&&(identical(other.msisdn, msisdn) || other.msisdn == msisdn)&&(identical(other.source, source) || other.source == source)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,msisdn,source,createdAt);

@override
String toString() {
  return 'SmsOptOut(msisdn: $msisdn, source: $source, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$SmsOptOutCopyWith<$Res> implements $SmsOptOutCopyWith<$Res> {
  factory _$SmsOptOutCopyWith(_SmsOptOut value, $Res Function(_SmsOptOut) _then) = __$SmsOptOutCopyWithImpl;
@override @useResult
$Res call({
 String msisdn, String source, DateTime createdAt
});




}
/// @nodoc
class __$SmsOptOutCopyWithImpl<$Res>
    implements _$SmsOptOutCopyWith<$Res> {
  __$SmsOptOutCopyWithImpl(this._self, this._then);

  final _SmsOptOut _self;
  final $Res Function(_SmsOptOut) _then;

/// Create a copy of SmsOptOut
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? msisdn = null,Object? source = null,Object? createdAt = null,}) {
  return _then(_SmsOptOut(
msisdn: null == msisdn ? _self.msisdn : msisdn // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
