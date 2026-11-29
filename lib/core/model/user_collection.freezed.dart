// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_collection.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserCollection {

 String get systemId;/// The owned box, or null when the user owns only singles.
 String? get baseSetId; List<String> get added; List<String> get removed;
/// Create a copy of UserCollection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserCollectionCopyWith<UserCollection> get copyWith => _$UserCollectionCopyWithImpl<UserCollection>(this as UserCollection, _$identity);

  /// Serializes this UserCollection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserCollection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserCollection&&(identical(other.systemId, _this.systemId) || other.systemId == _this.systemId)&&(identical(other.baseSetId, _this.baseSetId) || other.baseSetId == _this.baseSetId)&&const DeepCollectionEquality().equals(other.added, _this.added)&&const DeepCollectionEquality().equals(other.removed, _this.removed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserCollection;
  return Object.hash(runtimeType,_this.systemId,_this.baseSetId,const DeepCollectionEquality().hash(_this.added),const DeepCollectionEquality().hash(_this.removed));
}

@override
String toString() {
  final _this = this as UserCollection;
  return 'UserCollection(systemId: ${_this.systemId}, baseSetId: ${_this.baseSetId}, added: ${_this.added}, removed: ${_this.removed})';
}


}

/// @nodoc
abstract mixin class $UserCollectionCopyWith<$Res>  {
  factory $UserCollectionCopyWith(UserCollection value, $Res Function(UserCollection) _then) = _$UserCollectionCopyWithImpl;
@useResult
$Res call({
 String systemId, String? baseSetId, List<String> added, List<String> removed
});




}
/// @nodoc
class _$UserCollectionCopyWithImpl<$Res>
    implements $UserCollectionCopyWith<$Res> {
  _$UserCollectionCopyWithImpl(this._self, this._then);

  final UserCollection _self;
  final $Res Function(UserCollection) _then;

/// Create a copy of UserCollection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? systemId = null,Object? baseSetId = freezed,Object? added = null,Object? removed = null,}) {
  return _then(UserCollection(
systemId: null == systemId ? _self.systemId : systemId // ignore: cast_nullable_to_non_nullable
as String,baseSetId: freezed == baseSetId ? _self.baseSetId : baseSetId // ignore: cast_nullable_to_non_nullable
as String?,added: null == added ? _self.added : added // ignore: cast_nullable_to_non_nullable
as List<String>,removed: null == removed ? _self.removed : removed // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [UserCollection].
extension UserCollectionPatterns on UserCollection {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserCollection value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserCollection() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserCollection value)  $default,){
final _that = this;
switch (_that) {
case _UserCollection():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserCollection value)?  $default,){
final _that = this;
switch (_that) {
case _UserCollection() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String systemId,  String? baseSetId,  List<String> added,  List<String> removed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserCollection() when $default != null:
return $default(_that.systemId,_that.baseSetId,_that.added,_that.removed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String systemId,  String? baseSetId,  List<String> added,  List<String> removed)  $default,) {final _that = this;
switch (_that) {
case _UserCollection():
return $default(_that.systemId,_that.baseSetId,_that.added,_that.removed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String systemId,  String? baseSetId,  List<String> added,  List<String> removed)?  $default,) {final _that = this;
switch (_that) {
case _UserCollection() when $default != null:
return $default(_that.systemId,_that.baseSetId,_that.added,_that.removed);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserCollection implements UserCollection {
  const _UserCollection({required this.systemId, this.baseSetId,  List<String> added = const <String>[],  List<String> removed = const <String>[]}): _added = added,_removed = removed;
  factory _UserCollection.fromJson(Map<String, dynamic> json) => _$UserCollectionFromJson(json);

@override final  String systemId;
/// The owned box, or null when the user owns only singles.
@override final  String? baseSetId;
 final  List<String> _added;
@override@JsonKey() List<String> get added {
  if (_added is EqualUnmodifiableListView) return _added;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_added);
}

 final  List<String> _removed;
@override@JsonKey() List<String> get removed {
  if (_removed is EqualUnmodifiableListView) return _removed;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_removed);
}


/// Create a copy of UserCollection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserCollectionCopyWith<_UserCollection> get copyWith => __$UserCollectionCopyWithImpl<_UserCollection>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserCollectionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserCollection&&(identical(other.systemId, systemId) || other.systemId == systemId)&&(identical(other.baseSetId, baseSetId) || other.baseSetId == baseSetId)&&const DeepCollectionEquality().equals(other.added, _added)&&const DeepCollectionEquality().equals(other.removed, _removed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,systemId,baseSetId,const DeepCollectionEquality().hash(_added),const DeepCollectionEquality().hash(_removed));
}

@override
String toString() {
    return 'UserCollection(systemId: $systemId, baseSetId: $baseSetId, added: $added, removed: $removed)';
}


}

/// @nodoc
abstract mixin class _$UserCollectionCopyWith<$Res> implements $UserCollectionCopyWith<$Res> {
  factory _$UserCollectionCopyWith(_UserCollection value, $Res Function(_UserCollection) _then) = __$UserCollectionCopyWithImpl;
@override @useResult
$Res call({
 String systemId, String? baseSetId, List<String> added, List<String> removed
});




}
/// @nodoc
class __$UserCollectionCopyWithImpl<$Res>
    implements _$UserCollectionCopyWith<$Res> {
  __$UserCollectionCopyWithImpl(this._self, this._then);

  final _UserCollection _self;
  final $Res Function(_UserCollection) _then;

/// Create a copy of UserCollection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? systemId = null,Object? baseSetId = freezed,Object? added = null,Object? removed = null,}) {
  return _then(_UserCollection(
systemId: null == systemId ? _self.systemId : systemId // ignore: cast_nullable_to_non_nullable
as String,baseSetId: freezed == baseSetId ? _self.baseSetId : baseSetId // ignore: cast_nullable_to_non_nullable
as String?,added: null == added ? _self._added : added // ignore: cast_nullable_to_non_nullable
as List<String>,removed: null == removed ? _self._removed : removed // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$ColorOverride {

 String get systemId; String get code;/// Measured colour as `#RRGGBB`.
 String get hex;/// Where the value came from, e.g. `calibration`.
 String get source;
/// Create a copy of ColorOverride
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ColorOverrideCopyWith<ColorOverride> get copyWith => _$ColorOverrideCopyWithImpl<ColorOverride>(this as ColorOverride, _$identity);

  /// Serializes this ColorOverride to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ColorOverride;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ColorOverride&&(identical(other.systemId, _this.systemId) || other.systemId == _this.systemId)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.hex, _this.hex) || other.hex == _this.hex)&&(identical(other.source, _this.source) || other.source == _this.source));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ColorOverride;
  return Object.hash(runtimeType,_this.systemId,_this.code,_this.hex,_this.source);
}

@override
String toString() {
  final _this = this as ColorOverride;
  return 'ColorOverride(systemId: ${_this.systemId}, code: ${_this.code}, hex: ${_this.hex}, source: ${_this.source})';
}


}

/// @nodoc
abstract mixin class $ColorOverrideCopyWith<$Res>  {
  factory $ColorOverrideCopyWith(ColorOverride value, $Res Function(ColorOverride) _then) = _$ColorOverrideCopyWithImpl;
@useResult
$Res call({
 String systemId, String code, String hex, String source
});




}
/// @nodoc
class _$ColorOverrideCopyWithImpl<$Res>
    implements $ColorOverrideCopyWith<$Res> {
  _$ColorOverrideCopyWithImpl(this._self, this._then);

  final ColorOverride _self;
  final $Res Function(ColorOverride) _then;

/// Create a copy of ColorOverride
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? systemId = null,Object? code = null,Object? hex = null,Object? source = null,}) {
  return _then(ColorOverride(
systemId: null == systemId ? _self.systemId : systemId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,hex: null == hex ? _self.hex : hex // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ColorOverride].
extension ColorOverridePatterns on ColorOverride {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ColorOverride value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ColorOverride() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ColorOverride value)  $default,){
final _that = this;
switch (_that) {
case _ColorOverride():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ColorOverride value)?  $default,){
final _that = this;
switch (_that) {
case _ColorOverride() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String systemId,  String code,  String hex,  String source)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ColorOverride() when $default != null:
return $default(_that.systemId,_that.code,_that.hex,_that.source);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String systemId,  String code,  String hex,  String source)  $default,) {final _that = this;
switch (_that) {
case _ColorOverride():
return $default(_that.systemId,_that.code,_that.hex,_that.source);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String systemId,  String code,  String hex,  String source)?  $default,) {final _that = this;
switch (_that) {
case _ColorOverride() when $default != null:
return $default(_that.systemId,_that.code,_that.hex,_that.source);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ColorOverride implements ColorOverride {
  const _ColorOverride({required this.systemId, required this.code, required this.hex, required this.source});
  factory _ColorOverride.fromJson(Map<String, dynamic> json) => _$ColorOverrideFromJson(json);

@override final  String systemId;
@override final  String code;
/// Measured colour as `#RRGGBB`.
@override final  String hex;
/// Where the value came from, e.g. `calibration`.
@override final  String source;

/// Create a copy of ColorOverride
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ColorOverrideCopyWith<_ColorOverride> get copyWith => __$ColorOverrideCopyWithImpl<_ColorOverride>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ColorOverrideToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ColorOverride&&(identical(other.systemId, systemId) || other.systemId == systemId)&&(identical(other.code, code) || other.code == code)&&(identical(other.hex, hex) || other.hex == hex)&&(identical(other.source, source) || other.source == source));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,systemId,code,hex,source);
}

@override
String toString() {
    return 'ColorOverride(systemId: $systemId, code: $code, hex: $hex, source: $source)';
}


}

/// @nodoc
abstract mixin class _$ColorOverrideCopyWith<$Res> implements $ColorOverrideCopyWith<$Res> {
  factory _$ColorOverrideCopyWith(_ColorOverride value, $Res Function(_ColorOverride) _then) = __$ColorOverrideCopyWithImpl;
@override @useResult
$Res call({
 String systemId, String code, String hex, String source
});




}
/// @nodoc
class __$ColorOverrideCopyWithImpl<$Res>
    implements _$ColorOverrideCopyWith<$Res> {
  __$ColorOverrideCopyWithImpl(this._self, this._then);

  final _ColorOverride _self;
  final $Res Function(_ColorOverride) _then;

/// Create a copy of ColorOverride
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? systemId = null,Object? code = null,Object? hex = null,Object? source = null,}) {
  return _then(_ColorOverride(
systemId: null == systemId ? _self.systemId : systemId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,hex: null == hex ? _self.hex : hex // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
