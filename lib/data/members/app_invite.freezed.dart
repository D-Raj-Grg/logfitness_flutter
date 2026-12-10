// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_invite.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppInvitePreview {

 String get body; String? get subject; String? get link;/// Why this text cannot go yet (a link not set up, text too long), or
/// null. A non-null value blocks Send.
 String? get problem;/// The masked destination for the chosen channel ("98413xxxxx",
/// "r***@x.com").
 String? get to; bool get canSms; bool get canEmail; String? get smsProblem; String? get emailProblem;/// The gym's raw "Download page" wording, placeholders intact, so Custom
/// can start from it. Null when the gym has none.
 String? get template;
/// Create a copy of AppInvitePreview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppInvitePreviewCopyWith<AppInvitePreview> get copyWith => _$AppInvitePreviewCopyWithImpl<AppInvitePreview>(this as AppInvitePreview, _$identity);

  /// Serializes this AppInvitePreview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppInvitePreview&&(identical(other.body, body) || other.body == body)&&(identical(other.subject, subject) || other.subject == subject)&&(identical(other.link, link) || other.link == link)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.to, to) || other.to == to)&&(identical(other.canSms, canSms) || other.canSms == canSms)&&(identical(other.canEmail, canEmail) || other.canEmail == canEmail)&&(identical(other.smsProblem, smsProblem) || other.smsProblem == smsProblem)&&(identical(other.emailProblem, emailProblem) || other.emailProblem == emailProblem)&&(identical(other.template, template) || other.template == template));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,body,subject,link,problem,to,canSms,canEmail,smsProblem,emailProblem,template);

@override
String toString() {
  return 'AppInvitePreview(body: $body, subject: $subject, link: $link, problem: $problem, to: $to, canSms: $canSms, canEmail: $canEmail, smsProblem: $smsProblem, emailProblem: $emailProblem, template: $template)';
}


}

/// @nodoc
abstract mixin class $AppInvitePreviewCopyWith<$Res>  {
  factory $AppInvitePreviewCopyWith(AppInvitePreview value, $Res Function(AppInvitePreview) _then) = _$AppInvitePreviewCopyWithImpl;
@useResult
$Res call({
 String body, String? subject, String? link, String? problem, String? to, bool canSms, bool canEmail, String? smsProblem, String? emailProblem, String? template
});




}
/// @nodoc
class _$AppInvitePreviewCopyWithImpl<$Res>
    implements $AppInvitePreviewCopyWith<$Res> {
  _$AppInvitePreviewCopyWithImpl(this._self, this._then);

  final AppInvitePreview _self;
  final $Res Function(AppInvitePreview) _then;

/// Create a copy of AppInvitePreview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? body = null,Object? subject = freezed,Object? link = freezed,Object? problem = freezed,Object? to = freezed,Object? canSms = null,Object? canEmail = null,Object? smsProblem = freezed,Object? emailProblem = freezed,Object? template = freezed,}) {
  return _then(_self.copyWith(
body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,subject: freezed == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as String?,link: freezed == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String?,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,to: freezed == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as String?,canSms: null == canSms ? _self.canSms : canSms // ignore: cast_nullable_to_non_nullable
as bool,canEmail: null == canEmail ? _self.canEmail : canEmail // ignore: cast_nullable_to_non_nullable
as bool,smsProblem: freezed == smsProblem ? _self.smsProblem : smsProblem // ignore: cast_nullable_to_non_nullable
as String?,emailProblem: freezed == emailProblem ? _self.emailProblem : emailProblem // ignore: cast_nullable_to_non_nullable
as String?,template: freezed == template ? _self.template : template // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppInvitePreview].
extension AppInvitePreviewPatterns on AppInvitePreview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppInvitePreview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppInvitePreview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppInvitePreview value)  $default,){
final _that = this;
switch (_that) {
case _AppInvitePreview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppInvitePreview value)?  $default,){
final _that = this;
switch (_that) {
case _AppInvitePreview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String body,  String? subject,  String? link,  String? problem,  String? to,  bool canSms,  bool canEmail,  String? smsProblem,  String? emailProblem,  String? template)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppInvitePreview() when $default != null:
return $default(_that.body,_that.subject,_that.link,_that.problem,_that.to,_that.canSms,_that.canEmail,_that.smsProblem,_that.emailProblem,_that.template);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String body,  String? subject,  String? link,  String? problem,  String? to,  bool canSms,  bool canEmail,  String? smsProblem,  String? emailProblem,  String? template)  $default,) {final _that = this;
switch (_that) {
case _AppInvitePreview():
return $default(_that.body,_that.subject,_that.link,_that.problem,_that.to,_that.canSms,_that.canEmail,_that.smsProblem,_that.emailProblem,_that.template);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String body,  String? subject,  String? link,  String? problem,  String? to,  bool canSms,  bool canEmail,  String? smsProblem,  String? emailProblem,  String? template)?  $default,) {final _that = this;
switch (_that) {
case _AppInvitePreview() when $default != null:
return $default(_that.body,_that.subject,_that.link,_that.problem,_that.to,_that.canSms,_that.canEmail,_that.smsProblem,_that.emailProblem,_that.template);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _AppInvitePreview implements AppInvitePreview {
  const _AppInvitePreview({required this.body, this.subject, this.link, this.problem, this.to, required this.canSms, required this.canEmail, this.smsProblem, this.emailProblem, this.template});
  factory _AppInvitePreview.fromJson(Map<String, dynamic> json) => _$AppInvitePreviewFromJson(json);

@override final  String body;
@override final  String? subject;
@override final  String? link;
/// Why this text cannot go yet (a link not set up, text too long), or
/// null. A non-null value blocks Send.
@override final  String? problem;
/// The masked destination for the chosen channel ("98413xxxxx",
/// "r***@x.com").
@override final  String? to;
@override final  bool canSms;
@override final  bool canEmail;
@override final  String? smsProblem;
@override final  String? emailProblem;
/// The gym's raw "Download page" wording, placeholders intact, so Custom
/// can start from it. Null when the gym has none.
@override final  String? template;

/// Create a copy of AppInvitePreview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppInvitePreviewCopyWith<_AppInvitePreview> get copyWith => __$AppInvitePreviewCopyWithImpl<_AppInvitePreview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppInvitePreviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppInvitePreview&&(identical(other.body, body) || other.body == body)&&(identical(other.subject, subject) || other.subject == subject)&&(identical(other.link, link) || other.link == link)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.to, to) || other.to == to)&&(identical(other.canSms, canSms) || other.canSms == canSms)&&(identical(other.canEmail, canEmail) || other.canEmail == canEmail)&&(identical(other.smsProblem, smsProblem) || other.smsProblem == smsProblem)&&(identical(other.emailProblem, emailProblem) || other.emailProblem == emailProblem)&&(identical(other.template, template) || other.template == template));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,body,subject,link,problem,to,canSms,canEmail,smsProblem,emailProblem,template);

@override
String toString() {
  return 'AppInvitePreview(body: $body, subject: $subject, link: $link, problem: $problem, to: $to, canSms: $canSms, canEmail: $canEmail, smsProblem: $smsProblem, emailProblem: $emailProblem, template: $template)';
}


}

/// @nodoc
abstract mixin class _$AppInvitePreviewCopyWith<$Res> implements $AppInvitePreviewCopyWith<$Res> {
  factory _$AppInvitePreviewCopyWith(_AppInvitePreview value, $Res Function(_AppInvitePreview) _then) = __$AppInvitePreviewCopyWithImpl;
@override @useResult
$Res call({
 String body, String? subject, String? link, String? problem, String? to, bool canSms, bool canEmail, String? smsProblem, String? emailProblem, String? template
});




}
/// @nodoc
class __$AppInvitePreviewCopyWithImpl<$Res>
    implements _$AppInvitePreviewCopyWith<$Res> {
  __$AppInvitePreviewCopyWithImpl(this._self, this._then);

  final _AppInvitePreview _self;
  final $Res Function(_AppInvitePreview) _then;

/// Create a copy of AppInvitePreview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? body = null,Object? subject = freezed,Object? link = freezed,Object? problem = freezed,Object? to = freezed,Object? canSms = null,Object? canEmail = null,Object? smsProblem = freezed,Object? emailProblem = freezed,Object? template = freezed,}) {
  return _then(_AppInvitePreview(
body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,subject: freezed == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as String?,link: freezed == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String?,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,to: freezed == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as String?,canSms: null == canSms ? _self.canSms : canSms // ignore: cast_nullable_to_non_nullable
as bool,canEmail: null == canEmail ? _self.canEmail : canEmail // ignore: cast_nullable_to_non_nullable
as bool,smsProblem: freezed == smsProblem ? _self.smsProblem : smsProblem // ignore: cast_nullable_to_non_nullable
as String?,emailProblem: freezed == emailProblem ? _self.emailProblem : emailProblem // ignore: cast_nullable_to_non_nullable
as String?,template: freezed == template ? _self.template : template // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$AppInviteBulkCount {

/// Members who would get an invite.
 int get eligible;/// Skipped: no mobile (or no email) on file for the chosen channel.
 int get noContact;/// Skipped: invited in the last seven days.
 int get recentlyInvited;/// Already signed in. Excluded for `not_on_app`; for `all_active` they are
/// inside [eligible] and their PIN changes.
 int get onApp;/// One eligible member to render the preview with, or null.
 String? get sampleMemberId;
/// Create a copy of AppInviteBulkCount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppInviteBulkCountCopyWith<AppInviteBulkCount> get copyWith => _$AppInviteBulkCountCopyWithImpl<AppInviteBulkCount>(this as AppInviteBulkCount, _$identity);

  /// Serializes this AppInviteBulkCount to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppInviteBulkCount&&(identical(other.eligible, eligible) || other.eligible == eligible)&&(identical(other.noContact, noContact) || other.noContact == noContact)&&(identical(other.recentlyInvited, recentlyInvited) || other.recentlyInvited == recentlyInvited)&&(identical(other.onApp, onApp) || other.onApp == onApp)&&(identical(other.sampleMemberId, sampleMemberId) || other.sampleMemberId == sampleMemberId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,eligible,noContact,recentlyInvited,onApp,sampleMemberId);

@override
String toString() {
  return 'AppInviteBulkCount(eligible: $eligible, noContact: $noContact, recentlyInvited: $recentlyInvited, onApp: $onApp, sampleMemberId: $sampleMemberId)';
}


}

/// @nodoc
abstract mixin class $AppInviteBulkCountCopyWith<$Res>  {
  factory $AppInviteBulkCountCopyWith(AppInviteBulkCount value, $Res Function(AppInviteBulkCount) _then) = _$AppInviteBulkCountCopyWithImpl;
@useResult
$Res call({
 int eligible, int noContact, int recentlyInvited, int onApp, String? sampleMemberId
});




}
/// @nodoc
class _$AppInviteBulkCountCopyWithImpl<$Res>
    implements $AppInviteBulkCountCopyWith<$Res> {
  _$AppInviteBulkCountCopyWithImpl(this._self, this._then);

  final AppInviteBulkCount _self;
  final $Res Function(AppInviteBulkCount) _then;

/// Create a copy of AppInviteBulkCount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? eligible = null,Object? noContact = null,Object? recentlyInvited = null,Object? onApp = null,Object? sampleMemberId = freezed,}) {
  return _then(_self.copyWith(
eligible: null == eligible ? _self.eligible : eligible // ignore: cast_nullable_to_non_nullable
as int,noContact: null == noContact ? _self.noContact : noContact // ignore: cast_nullable_to_non_nullable
as int,recentlyInvited: null == recentlyInvited ? _self.recentlyInvited : recentlyInvited // ignore: cast_nullable_to_non_nullable
as int,onApp: null == onApp ? _self.onApp : onApp // ignore: cast_nullable_to_non_nullable
as int,sampleMemberId: freezed == sampleMemberId ? _self.sampleMemberId : sampleMemberId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppInviteBulkCount].
extension AppInviteBulkCountPatterns on AppInviteBulkCount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppInviteBulkCount value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppInviteBulkCount() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppInviteBulkCount value)  $default,){
final _that = this;
switch (_that) {
case _AppInviteBulkCount():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppInviteBulkCount value)?  $default,){
final _that = this;
switch (_that) {
case _AppInviteBulkCount() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int eligible,  int noContact,  int recentlyInvited,  int onApp,  String? sampleMemberId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppInviteBulkCount() when $default != null:
return $default(_that.eligible,_that.noContact,_that.recentlyInvited,_that.onApp,_that.sampleMemberId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int eligible,  int noContact,  int recentlyInvited,  int onApp,  String? sampleMemberId)  $default,) {final _that = this;
switch (_that) {
case _AppInviteBulkCount():
return $default(_that.eligible,_that.noContact,_that.recentlyInvited,_that.onApp,_that.sampleMemberId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int eligible,  int noContact,  int recentlyInvited,  int onApp,  String? sampleMemberId)?  $default,) {final _that = this;
switch (_that) {
case _AppInviteBulkCount() when $default != null:
return $default(_that.eligible,_that.noContact,_that.recentlyInvited,_that.onApp,_that.sampleMemberId);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _AppInviteBulkCount implements AppInviteBulkCount {
  const _AppInviteBulkCount({required this.eligible, required this.noContact, required this.recentlyInvited, required this.onApp, this.sampleMemberId});
  factory _AppInviteBulkCount.fromJson(Map<String, dynamic> json) => _$AppInviteBulkCountFromJson(json);

/// Members who would get an invite.
@override final  int eligible;
/// Skipped: no mobile (or no email) on file for the chosen channel.
@override final  int noContact;
/// Skipped: invited in the last seven days.
@override final  int recentlyInvited;
/// Already signed in. Excluded for `not_on_app`; for `all_active` they are
/// inside [eligible] and their PIN changes.
@override final  int onApp;
/// One eligible member to render the preview with, or null.
@override final  String? sampleMemberId;

/// Create a copy of AppInviteBulkCount
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppInviteBulkCountCopyWith<_AppInviteBulkCount> get copyWith => __$AppInviteBulkCountCopyWithImpl<_AppInviteBulkCount>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppInviteBulkCountToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppInviteBulkCount&&(identical(other.eligible, eligible) || other.eligible == eligible)&&(identical(other.noContact, noContact) || other.noContact == noContact)&&(identical(other.recentlyInvited, recentlyInvited) || other.recentlyInvited == recentlyInvited)&&(identical(other.onApp, onApp) || other.onApp == onApp)&&(identical(other.sampleMemberId, sampleMemberId) || other.sampleMemberId == sampleMemberId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,eligible,noContact,recentlyInvited,onApp,sampleMemberId);

@override
String toString() {
  return 'AppInviteBulkCount(eligible: $eligible, noContact: $noContact, recentlyInvited: $recentlyInvited, onApp: $onApp, sampleMemberId: $sampleMemberId)';
}


}

/// @nodoc
abstract mixin class _$AppInviteBulkCountCopyWith<$Res> implements $AppInviteBulkCountCopyWith<$Res> {
  factory _$AppInviteBulkCountCopyWith(_AppInviteBulkCount value, $Res Function(_AppInviteBulkCount) _then) = __$AppInviteBulkCountCopyWithImpl;
@override @useResult
$Res call({
 int eligible, int noContact, int recentlyInvited, int onApp, String? sampleMemberId
});




}
/// @nodoc
class __$AppInviteBulkCountCopyWithImpl<$Res>
    implements _$AppInviteBulkCountCopyWith<$Res> {
  __$AppInviteBulkCountCopyWithImpl(this._self, this._then);

  final _AppInviteBulkCount _self;
  final $Res Function(_AppInviteBulkCount) _then;

/// Create a copy of AppInviteBulkCount
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? eligible = null,Object? noContact = null,Object? recentlyInvited = null,Object? onApp = null,Object? sampleMemberId = freezed,}) {
  return _then(_AppInviteBulkCount(
eligible: null == eligible ? _self.eligible : eligible // ignore: cast_nullable_to_non_nullable
as int,noContact: null == noContact ? _self.noContact : noContact // ignore: cast_nullable_to_non_nullable
as int,recentlyInvited: null == recentlyInvited ? _self.recentlyInvited : recentlyInvited // ignore: cast_nullable_to_non_nullable
as int,onApp: null == onApp ? _self.onApp : onApp // ignore: cast_nullable_to_non_nullable
as int,sampleMemberId: freezed == sampleMemberId ? _self.sampleMemberId : sampleMemberId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$AppInviteBulkSummary {

 int get sent; int get skipped; int get failed;/// The first failure's sentence, when any failed.
 String? get firstError;
/// Create a copy of AppInviteBulkSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppInviteBulkSummaryCopyWith<AppInviteBulkSummary> get copyWith => _$AppInviteBulkSummaryCopyWithImpl<AppInviteBulkSummary>(this as AppInviteBulkSummary, _$identity);

  /// Serializes this AppInviteBulkSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppInviteBulkSummary&&(identical(other.sent, sent) || other.sent == sent)&&(identical(other.skipped, skipped) || other.skipped == skipped)&&(identical(other.failed, failed) || other.failed == failed)&&(identical(other.firstError, firstError) || other.firstError == firstError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sent,skipped,failed,firstError);

@override
String toString() {
  return 'AppInviteBulkSummary(sent: $sent, skipped: $skipped, failed: $failed, firstError: $firstError)';
}


}

/// @nodoc
abstract mixin class $AppInviteBulkSummaryCopyWith<$Res>  {
  factory $AppInviteBulkSummaryCopyWith(AppInviteBulkSummary value, $Res Function(AppInviteBulkSummary) _then) = _$AppInviteBulkSummaryCopyWithImpl;
@useResult
$Res call({
 int sent, int skipped, int failed, String? firstError
});




}
/// @nodoc
class _$AppInviteBulkSummaryCopyWithImpl<$Res>
    implements $AppInviteBulkSummaryCopyWith<$Res> {
  _$AppInviteBulkSummaryCopyWithImpl(this._self, this._then);

  final AppInviteBulkSummary _self;
  final $Res Function(AppInviteBulkSummary) _then;

/// Create a copy of AppInviteBulkSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sent = null,Object? skipped = null,Object? failed = null,Object? firstError = freezed,}) {
  return _then(_self.copyWith(
sent: null == sent ? _self.sent : sent // ignore: cast_nullable_to_non_nullable
as int,skipped: null == skipped ? _self.skipped : skipped // ignore: cast_nullable_to_non_nullable
as int,failed: null == failed ? _self.failed : failed // ignore: cast_nullable_to_non_nullable
as int,firstError: freezed == firstError ? _self.firstError : firstError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppInviteBulkSummary].
extension AppInviteBulkSummaryPatterns on AppInviteBulkSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppInviteBulkSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppInviteBulkSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppInviteBulkSummary value)  $default,){
final _that = this;
switch (_that) {
case _AppInviteBulkSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppInviteBulkSummary value)?  $default,){
final _that = this;
switch (_that) {
case _AppInviteBulkSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int sent,  int skipped,  int failed,  String? firstError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppInviteBulkSummary() when $default != null:
return $default(_that.sent,_that.skipped,_that.failed,_that.firstError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int sent,  int skipped,  int failed,  String? firstError)  $default,) {final _that = this;
switch (_that) {
case _AppInviteBulkSummary():
return $default(_that.sent,_that.skipped,_that.failed,_that.firstError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int sent,  int skipped,  int failed,  String? firstError)?  $default,) {final _that = this;
switch (_that) {
case _AppInviteBulkSummary() when $default != null:
return $default(_that.sent,_that.skipped,_that.failed,_that.firstError);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _AppInviteBulkSummary implements AppInviteBulkSummary {
  const _AppInviteBulkSummary({required this.sent, required this.skipped, required this.failed, this.firstError});
  factory _AppInviteBulkSummary.fromJson(Map<String, dynamic> json) => _$AppInviteBulkSummaryFromJson(json);

@override final  int sent;
@override final  int skipped;
@override final  int failed;
/// The first failure's sentence, when any failed.
@override final  String? firstError;

/// Create a copy of AppInviteBulkSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppInviteBulkSummaryCopyWith<_AppInviteBulkSummary> get copyWith => __$AppInviteBulkSummaryCopyWithImpl<_AppInviteBulkSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppInviteBulkSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppInviteBulkSummary&&(identical(other.sent, sent) || other.sent == sent)&&(identical(other.skipped, skipped) || other.skipped == skipped)&&(identical(other.failed, failed) || other.failed == failed)&&(identical(other.firstError, firstError) || other.firstError == firstError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sent,skipped,failed,firstError);

@override
String toString() {
  return 'AppInviteBulkSummary(sent: $sent, skipped: $skipped, failed: $failed, firstError: $firstError)';
}


}

/// @nodoc
abstract mixin class _$AppInviteBulkSummaryCopyWith<$Res> implements $AppInviteBulkSummaryCopyWith<$Res> {
  factory _$AppInviteBulkSummaryCopyWith(_AppInviteBulkSummary value, $Res Function(_AppInviteBulkSummary) _then) = __$AppInviteBulkSummaryCopyWithImpl;
@override @useResult
$Res call({
 int sent, int skipped, int failed, String? firstError
});




}
/// @nodoc
class __$AppInviteBulkSummaryCopyWithImpl<$Res>
    implements _$AppInviteBulkSummaryCopyWith<$Res> {
  __$AppInviteBulkSummaryCopyWithImpl(this._self, this._then);

  final _AppInviteBulkSummary _self;
  final $Res Function(_AppInviteBulkSummary) _then;

/// Create a copy of AppInviteBulkSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sent = null,Object? skipped = null,Object? failed = null,Object? firstError = freezed,}) {
  return _then(_AppInviteBulkSummary(
sent: null == sent ? _self.sent : sent // ignore: cast_nullable_to_non_nullable
as int,skipped: null == skipped ? _self.skipped : skipped // ignore: cast_nullable_to_non_nullable
as int,failed: null == failed ? _self.failed : failed // ignore: cast_nullable_to_non_nullable
as int,firstError: freezed == firstError ? _self.firstError : firstError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
