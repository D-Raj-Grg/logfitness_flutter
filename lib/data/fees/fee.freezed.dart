// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fee.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Fee {

 String get id; String get orgId; String get name; FeeChargeRule get chargeRule;// Money is integer paisa end to end. Never a double, never converted here.
 int get amountPaisa;// On for every plan, including plans created later. `planIds` is then empty.
 bool get allPlans; List<String> get planIds; bool get isActive; int get sortOrder;
/// Create a copy of Fee
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeeCopyWith<Fee> get copyWith => _$FeeCopyWithImpl<Fee>(this as Fee, _$identity);

  /// Serializes this Fee to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Fee&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.name, name) || other.name == name)&&(identical(other.chargeRule, chargeRule) || other.chargeRule == chargeRule)&&(identical(other.amountPaisa, amountPaisa) || other.amountPaisa == amountPaisa)&&(identical(other.allPlans, allPlans) || other.allPlans == allPlans)&&const DeepCollectionEquality().equals(other.planIds, planIds)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,name,chargeRule,amountPaisa,allPlans,const DeepCollectionEquality().hash(planIds),isActive,sortOrder);

@override
String toString() {
  return 'Fee(id: $id, orgId: $orgId, name: $name, chargeRule: $chargeRule, amountPaisa: $amountPaisa, allPlans: $allPlans, planIds: $planIds, isActive: $isActive, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class $FeeCopyWith<$Res>  {
  factory $FeeCopyWith(Fee value, $Res Function(Fee) _then) = _$FeeCopyWithImpl;
@useResult
$Res call({
 String id, String orgId, String name, FeeChargeRule chargeRule, int amountPaisa, bool allPlans, List<String> planIds, bool isActive, int sortOrder
});




}
/// @nodoc
class _$FeeCopyWithImpl<$Res>
    implements $FeeCopyWith<$Res> {
  _$FeeCopyWithImpl(this._self, this._then);

  final Fee _self;
  final $Res Function(Fee) _then;

/// Create a copy of Fee
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orgId = null,Object? name = null,Object? chargeRule = null,Object? amountPaisa = null,Object? allPlans = null,Object? planIds = null,Object? isActive = null,Object? sortOrder = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,chargeRule: null == chargeRule ? _self.chargeRule : chargeRule // ignore: cast_nullable_to_non_nullable
as FeeChargeRule,amountPaisa: null == amountPaisa ? _self.amountPaisa : amountPaisa // ignore: cast_nullable_to_non_nullable
as int,allPlans: null == allPlans ? _self.allPlans : allPlans // ignore: cast_nullable_to_non_nullable
as bool,planIds: null == planIds ? _self.planIds : planIds // ignore: cast_nullable_to_non_nullable
as List<String>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Fee].
extension FeePatterns on Fee {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Fee value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Fee() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Fee value)  $default,){
final _that = this;
switch (_that) {
case _Fee():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Fee value)?  $default,){
final _that = this;
switch (_that) {
case _Fee() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orgId,  String name,  FeeChargeRule chargeRule,  int amountPaisa,  bool allPlans,  List<String> planIds,  bool isActive,  int sortOrder)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Fee() when $default != null:
return $default(_that.id,_that.orgId,_that.name,_that.chargeRule,_that.amountPaisa,_that.allPlans,_that.planIds,_that.isActive,_that.sortOrder);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orgId,  String name,  FeeChargeRule chargeRule,  int amountPaisa,  bool allPlans,  List<String> planIds,  bool isActive,  int sortOrder)  $default,) {final _that = this;
switch (_that) {
case _Fee():
return $default(_that.id,_that.orgId,_that.name,_that.chargeRule,_that.amountPaisa,_that.allPlans,_that.planIds,_that.isActive,_that.sortOrder);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orgId,  String name,  FeeChargeRule chargeRule,  int amountPaisa,  bool allPlans,  List<String> planIds,  bool isActive,  int sortOrder)?  $default,) {final _that = this;
switch (_that) {
case _Fee() when $default != null:
return $default(_that.id,_that.orgId,_that.name,_that.chargeRule,_that.amountPaisa,_that.allPlans,_that.planIds,_that.isActive,_that.sortOrder);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _Fee extends Fee {
  const _Fee({required this.id, required this.orgId, required this.name, required this.chargeRule, required this.amountPaisa, required this.allPlans, required final  List<String> planIds, required this.isActive, required this.sortOrder}): _planIds = planIds,super._();
  factory _Fee.fromJson(Map<String, dynamic> json) => _$FeeFromJson(json);

@override final  String id;
@override final  String orgId;
@override final  String name;
@override final  FeeChargeRule chargeRule;
// Money is integer paisa end to end. Never a double, never converted here.
@override final  int amountPaisa;
// On for every plan, including plans created later. `planIds` is then empty.
@override final  bool allPlans;
 final  List<String> _planIds;
@override List<String> get planIds {
  if (_planIds is EqualUnmodifiableListView) return _planIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_planIds);
}

@override final  bool isActive;
@override final  int sortOrder;

/// Create a copy of Fee
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FeeCopyWith<_Fee> get copyWith => __$FeeCopyWithImpl<_Fee>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FeeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Fee&&(identical(other.id, id) || other.id == id)&&(identical(other.orgId, orgId) || other.orgId == orgId)&&(identical(other.name, name) || other.name == name)&&(identical(other.chargeRule, chargeRule) || other.chargeRule == chargeRule)&&(identical(other.amountPaisa, amountPaisa) || other.amountPaisa == amountPaisa)&&(identical(other.allPlans, allPlans) || other.allPlans == allPlans)&&const DeepCollectionEquality().equals(other._planIds, _planIds)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,orgId,name,chargeRule,amountPaisa,allPlans,const DeepCollectionEquality().hash(_planIds),isActive,sortOrder);

@override
String toString() {
  return 'Fee(id: $id, orgId: $orgId, name: $name, chargeRule: $chargeRule, amountPaisa: $amountPaisa, allPlans: $allPlans, planIds: $planIds, isActive: $isActive, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class _$FeeCopyWith<$Res> implements $FeeCopyWith<$Res> {
  factory _$FeeCopyWith(_Fee value, $Res Function(_Fee) _then) = __$FeeCopyWithImpl;
@override @useResult
$Res call({
 String id, String orgId, String name, FeeChargeRule chargeRule, int amountPaisa, bool allPlans, List<String> planIds, bool isActive, int sortOrder
});




}
/// @nodoc
class __$FeeCopyWithImpl<$Res>
    implements _$FeeCopyWith<$Res> {
  __$FeeCopyWithImpl(this._self, this._then);

  final _Fee _self;
  final $Res Function(_Fee) _then;

/// Create a copy of Fee
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orgId = null,Object? name = null,Object? chargeRule = null,Object? amountPaisa = null,Object? allPlans = null,Object? planIds = null,Object? isActive = null,Object? sortOrder = null,}) {
  return _then(_Fee(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orgId: null == orgId ? _self.orgId : orgId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,chargeRule: null == chargeRule ? _self.chargeRule : chargeRule // ignore: cast_nullable_to_non_nullable
as FeeChargeRule,amountPaisa: null == amountPaisa ? _self.amountPaisa : amountPaisa // ignore: cast_nullable_to_non_nullable
as int,allPlans: null == allPlans ? _self.allPlans : allPlans // ignore: cast_nullable_to_non_nullable
as bool,planIds: null == planIds ? _self._planIds : planIds // ignore: cast_nullable_to_non_nullable
as List<String>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
