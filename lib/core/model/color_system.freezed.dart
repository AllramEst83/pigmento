// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'color_system.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ColorSystem {

 String get id; String get brand; String get name; String get medium; String get version; String get attribution;/// Every item in the system, in the manufacturer's own order.
 List<ColorItem> get items;/// The boxes the system is sold in.
 List<ColorSet> get sets;
/// Create a copy of ColorSystem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ColorSystemCopyWith<ColorSystem> get copyWith => _$ColorSystemCopyWithImpl<ColorSystem>(this as ColorSystem, _$identity);

  /// Serializes this ColorSystem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ColorSystem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ColorSystem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.brand, _this.brand) || other.brand == _this.brand)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.medium, _this.medium) || other.medium == _this.medium)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.attribution, _this.attribution) || other.attribution == _this.attribution)&&const DeepCollectionEquality().equals(other.items, _this.items)&&const DeepCollectionEquality().equals(other.sets, _this.sets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ColorSystem;
  return Object.hash(runtimeType,_this.id,_this.brand,_this.name,_this.medium,_this.version,_this.attribution,const DeepCollectionEquality().hash(_this.items),const DeepCollectionEquality().hash(_this.sets));
}

@override
String toString() {
  final _this = this as ColorSystem;
  return 'ColorSystem(id: ${_this.id}, brand: ${_this.brand}, name: ${_this.name}, medium: ${_this.medium}, version: ${_this.version}, attribution: ${_this.attribution}, items: ${_this.items}, sets: ${_this.sets})';
}


}

/// @nodoc
abstract mixin class $ColorSystemCopyWith<$Res>  {
  factory $ColorSystemCopyWith(ColorSystem value, $Res Function(ColorSystem) _then) = _$ColorSystemCopyWithImpl;
@useResult
$Res call({
 String id, String brand, String name, String medium, String version, String attribution, List<ColorItem> items, List<ColorSet> sets
});




}
/// @nodoc
class _$ColorSystemCopyWithImpl<$Res>
    implements $ColorSystemCopyWith<$Res> {
  _$ColorSystemCopyWithImpl(this._self, this._then);

  final ColorSystem _self;
  final $Res Function(ColorSystem) _then;

/// Create a copy of ColorSystem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? brand = null,Object? name = null,Object? medium = null,Object? version = null,Object? attribution = null,Object? items = null,Object? sets = null,}) {
  return _then(ColorSystem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,brand: null == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,medium: null == medium ? _self.medium : medium // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,attribution: null == attribution ? _self.attribution : attribution // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ColorItem>,sets: null == sets ? _self.sets : sets // ignore: cast_nullable_to_non_nullable
as List<ColorSet>,
  ));
}

}


/// Adds pattern-matching-related methods to [ColorSystem].
extension ColorSystemPatterns on ColorSystem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ColorSystem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ColorSystem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ColorSystem value)  $default,){
final _that = this;
switch (_that) {
case _ColorSystem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ColorSystem value)?  $default,){
final _that = this;
switch (_that) {
case _ColorSystem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String brand,  String name,  String medium,  String version,  String attribution,  List<ColorItem> items,  List<ColorSet> sets)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ColorSystem() when $default != null:
return $default(_that.id,_that.brand,_that.name,_that.medium,_that.version,_that.attribution,_that.items,_that.sets);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String brand,  String name,  String medium,  String version,  String attribution,  List<ColorItem> items,  List<ColorSet> sets)  $default,) {final _that = this;
switch (_that) {
case _ColorSystem():
return $default(_that.id,_that.brand,_that.name,_that.medium,_that.version,_that.attribution,_that.items,_that.sets);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String brand,  String name,  String medium,  String version,  String attribution,  List<ColorItem> items,  List<ColorSet> sets)?  $default,) {final _that = this;
switch (_that) {
case _ColorSystem() when $default != null:
return $default(_that.id,_that.brand,_that.name,_that.medium,_that.version,_that.attribution,_that.items,_that.sets);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ColorSystem implements ColorSystem {
  const _ColorSystem({required this.id, required this.brand, required this.name, required this.medium, required this.version, required this.attribution, required  List<ColorItem> items, required  List<ColorSet> sets}): _items = items,_sets = sets;
  factory _ColorSystem.fromJson(Map<String, dynamic> json) => _$ColorSystemFromJson(json);

@override final  String id;
@override final  String brand;
@override final  String name;
@override final  String medium;
@override final  String version;
@override final  String attribution;
/// Every item in the system, in the manufacturer's own order.
 final  List<ColorItem> _items;
/// Every item in the system, in the manufacturer's own order.
@override List<ColorItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// The boxes the system is sold in.
 final  List<ColorSet> _sets;
/// The boxes the system is sold in.
@override List<ColorSet> get sets {
  if (_sets is EqualUnmodifiableListView) return _sets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sets);
}


/// Create a copy of ColorSystem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ColorSystemCopyWith<_ColorSystem> get copyWith => __$ColorSystemCopyWithImpl<_ColorSystem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ColorSystemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ColorSystem&&(identical(other.id, id) || other.id == id)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.name, name) || other.name == name)&&(identical(other.medium, medium) || other.medium == medium)&&(identical(other.version, version) || other.version == version)&&(identical(other.attribution, attribution) || other.attribution == attribution)&&const DeepCollectionEquality().equals(other.items, _items)&&const DeepCollectionEquality().equals(other.sets, _sets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,brand,name,medium,version,attribution,const DeepCollectionEquality().hash(_items),const DeepCollectionEquality().hash(_sets));
}

@override
String toString() {
    return 'ColorSystem(id: $id, brand: $brand, name: $name, medium: $medium, version: $version, attribution: $attribution, items: $items, sets: $sets)';
}


}

/// @nodoc
abstract mixin class _$ColorSystemCopyWith<$Res> implements $ColorSystemCopyWith<$Res> {
  factory _$ColorSystemCopyWith(_ColorSystem value, $Res Function(_ColorSystem) _then) = __$ColorSystemCopyWithImpl;
@override @useResult
$Res call({
 String id, String brand, String name, String medium, String version, String attribution, List<ColorItem> items, List<ColorSet> sets
});




}
/// @nodoc
class __$ColorSystemCopyWithImpl<$Res>
    implements _$ColorSystemCopyWith<$Res> {
  __$ColorSystemCopyWithImpl(this._self, this._then);

  final _ColorSystem _self;
  final $Res Function(_ColorSystem) _then;

/// Create a copy of ColorSystem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? brand = null,Object? name = null,Object? medium = null,Object? version = null,Object? attribution = null,Object? items = null,Object? sets = null,}) {
  return _then(_ColorSystem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,brand: null == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,medium: null == medium ? _self.medium : medium // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,attribution: null == attribution ? _self.attribution : attribution // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ColorItem>,sets: null == sets ? _self._sets : sets // ignore: cast_nullable_to_non_nullable
as List<ColorSet>,
  ));
}


}


/// @nodoc
mixin _$ColorItem {

 String get code; String get name;/// Chart colour as `#RRGGBB`.
 String get hex; String? get lightfastness; List<String> get tags;
/// Create a copy of ColorItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ColorItemCopyWith<ColorItem> get copyWith => _$ColorItemCopyWithImpl<ColorItem>(this as ColorItem, _$identity);

  /// Serializes this ColorItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ColorItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ColorItem&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.hex, _this.hex) || other.hex == _this.hex)&&(identical(other.lightfastness, _this.lightfastness) || other.lightfastness == _this.lightfastness)&&const DeepCollectionEquality().equals(other.tags, _this.tags));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ColorItem;
  return Object.hash(runtimeType,_this.code,_this.name,_this.hex,_this.lightfastness,const DeepCollectionEquality().hash(_this.tags));
}

@override
String toString() {
  final _this = this as ColorItem;
  return 'ColorItem(code: ${_this.code}, name: ${_this.name}, hex: ${_this.hex}, lightfastness: ${_this.lightfastness}, tags: ${_this.tags})';
}


}

/// @nodoc
abstract mixin class $ColorItemCopyWith<$Res>  {
  factory $ColorItemCopyWith(ColorItem value, $Res Function(ColorItem) _then) = _$ColorItemCopyWithImpl;
@useResult
$Res call({
 String code, String name, String hex, String? lightfastness, List<String> tags
});




}
/// @nodoc
class _$ColorItemCopyWithImpl<$Res>
    implements $ColorItemCopyWith<$Res> {
  _$ColorItemCopyWithImpl(this._self, this._then);

  final ColorItem _self;
  final $Res Function(ColorItem) _then;

/// Create a copy of ColorItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? name = null,Object? hex = null,Object? lightfastness = freezed,Object? tags = null,}) {
  return _then(ColorItem(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hex: null == hex ? _self.hex : hex // ignore: cast_nullable_to_non_nullable
as String,lightfastness: freezed == lightfastness ? _self.lightfastness : lightfastness // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ColorItem].
extension ColorItemPatterns on ColorItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ColorItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ColorItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ColorItem value)  $default,){
final _that = this;
switch (_that) {
case _ColorItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ColorItem value)?  $default,){
final _that = this;
switch (_that) {
case _ColorItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String name,  String hex,  String? lightfastness,  List<String> tags)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ColorItem() when $default != null:
return $default(_that.code,_that.name,_that.hex,_that.lightfastness,_that.tags);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String name,  String hex,  String? lightfastness,  List<String> tags)  $default,) {final _that = this;
switch (_that) {
case _ColorItem():
return $default(_that.code,_that.name,_that.hex,_that.lightfastness,_that.tags);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String name,  String hex,  String? lightfastness,  List<String> tags)?  $default,) {final _that = this;
switch (_that) {
case _ColorItem() when $default != null:
return $default(_that.code,_that.name,_that.hex,_that.lightfastness,_that.tags);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ColorItem implements ColorItem {
  const _ColorItem({required this.code, required this.name, required this.hex, this.lightfastness,  List<String> tags = const <String>[]}): _tags = tags;
  factory _ColorItem.fromJson(Map<String, dynamic> json) => _$ColorItemFromJson(json);

@override final  String code;
@override final  String name;
/// Chart colour as `#RRGGBB`.
@override final  String hex;
@override final  String? lightfastness;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}


/// Create a copy of ColorItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ColorItemCopyWith<_ColorItem> get copyWith => __$ColorItemCopyWithImpl<_ColorItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ColorItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ColorItem&&(identical(other.code, code) || other.code == code)&&(identical(other.name, name) || other.name == name)&&(identical(other.hex, hex) || other.hex == hex)&&(identical(other.lightfastness, lightfastness) || other.lightfastness == lightfastness)&&const DeepCollectionEquality().equals(other.tags, _tags));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code,name,hex,lightfastness,const DeepCollectionEquality().hash(_tags));
}

@override
String toString() {
    return 'ColorItem(code: $code, name: $name, hex: $hex, lightfastness: $lightfastness, tags: $tags)';
}


}

/// @nodoc
abstract mixin class _$ColorItemCopyWith<$Res> implements $ColorItemCopyWith<$Res> {
  factory _$ColorItemCopyWith(_ColorItem value, $Res Function(_ColorItem) _then) = __$ColorItemCopyWithImpl;
@override @useResult
$Res call({
 String code, String name, String hex, String? lightfastness, List<String> tags
});




}
/// @nodoc
class __$ColorItemCopyWithImpl<$Res>
    implements _$ColorItemCopyWith<$Res> {
  __$ColorItemCopyWithImpl(this._self, this._then);

  final _ColorItem _self;
  final $Res Function(_ColorItem) _then;

/// Create a copy of ColorItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? name = null,Object? hex = null,Object? lightfastness = freezed,Object? tags = null,}) {
  return _then(_ColorItem(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hex: null == hex ? _self.hex : hex // ignore: cast_nullable_to_non_nullable
as String,lightfastness: freezed == lightfastness ? _self.lightfastness : lightfastness // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$ColorSet {

 String get id; String get label; int get size; List<String> get codes;
/// Create a copy of ColorSet
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ColorSetCopyWith<ColorSet> get copyWith => _$ColorSetCopyWithImpl<ColorSet>(this as ColorSet, _$identity);

  /// Serializes this ColorSet to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ColorSet;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ColorSet&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.size, _this.size) || other.size == _this.size)&&const DeepCollectionEquality().equals(other.codes, _this.codes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ColorSet;
  return Object.hash(runtimeType,_this.id,_this.label,_this.size,const DeepCollectionEquality().hash(_this.codes));
}

@override
String toString() {
  final _this = this as ColorSet;
  return 'ColorSet(id: ${_this.id}, label: ${_this.label}, size: ${_this.size}, codes: ${_this.codes})';
}


}

/// @nodoc
abstract mixin class $ColorSetCopyWith<$Res>  {
  factory $ColorSetCopyWith(ColorSet value, $Res Function(ColorSet) _then) = _$ColorSetCopyWithImpl;
@useResult
$Res call({
 String id, String label, int size, List<String> codes
});




}
/// @nodoc
class _$ColorSetCopyWithImpl<$Res>
    implements $ColorSetCopyWith<$Res> {
  _$ColorSetCopyWithImpl(this._self, this._then);

  final ColorSet _self;
  final $Res Function(ColorSet) _then;

/// Create a copy of ColorSet
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? label = null,Object? size = null,Object? codes = null,}) {
  return _then(ColorSet(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,codes: null == codes ? _self.codes : codes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ColorSet].
extension ColorSetPatterns on ColorSet {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ColorSet value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ColorSet() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ColorSet value)  $default,){
final _that = this;
switch (_that) {
case _ColorSet():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ColorSet value)?  $default,){
final _that = this;
switch (_that) {
case _ColorSet() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String label,  int size,  List<String> codes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ColorSet() when $default != null:
return $default(_that.id,_that.label,_that.size,_that.codes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String label,  int size,  List<String> codes)  $default,) {final _that = this;
switch (_that) {
case _ColorSet():
return $default(_that.id,_that.label,_that.size,_that.codes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String label,  int size,  List<String> codes)?  $default,) {final _that = this;
switch (_that) {
case _ColorSet() when $default != null:
return $default(_that.id,_that.label,_that.size,_that.codes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ColorSet implements ColorSet {
  const _ColorSet({required this.id, required this.label, required this.size, required  List<String> codes}): _codes = codes;
  factory _ColorSet.fromJson(Map<String, dynamic> json) => _$ColorSetFromJson(json);

@override final  String id;
@override final  String label;
@override final  int size;
 final  List<String> _codes;
@override List<String> get codes {
  if (_codes is EqualUnmodifiableListView) return _codes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_codes);
}


/// Create a copy of ColorSet
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ColorSetCopyWith<_ColorSet> get copyWith => __$ColorSetCopyWithImpl<_ColorSet>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ColorSetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ColorSet&&(identical(other.id, id) || other.id == id)&&(identical(other.label, label) || other.label == label)&&(identical(other.size, size) || other.size == size)&&const DeepCollectionEquality().equals(other.codes, _codes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,label,size,const DeepCollectionEquality().hash(_codes));
}

@override
String toString() {
    return 'ColorSet(id: $id, label: $label, size: $size, codes: $codes)';
}


}

/// @nodoc
abstract mixin class _$ColorSetCopyWith<$Res> implements $ColorSetCopyWith<$Res> {
  factory _$ColorSetCopyWith(_ColorSet value, $Res Function(_ColorSet) _then) = __$ColorSetCopyWithImpl;
@override @useResult
$Res call({
 String id, String label, int size, List<String> codes
});




}
/// @nodoc
class __$ColorSetCopyWithImpl<$Res>
    implements _$ColorSetCopyWith<$Res> {
  __$ColorSetCopyWithImpl(this._self, this._then);

  final _ColorSet _self;
  final $Res Function(_ColorSet) _then;

/// Create a copy of ColorSet
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? label = null,Object? size = null,Object? codes = null,}) {
  return _then(_ColorSet(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,codes: null == codes ? _self._codes : codes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

/// @nodoc
mixin _$ColorSystemSummary {

 String get id; String get brand; String get name;
/// Create a copy of ColorSystemSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ColorSystemSummaryCopyWith<ColorSystemSummary> get copyWith => _$ColorSystemSummaryCopyWithImpl<ColorSystemSummary>(this as ColorSystemSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ColorSystemSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ColorSystemSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.brand, _this.brand) || other.brand == _this.brand)&&(identical(other.name, _this.name) || other.name == _this.name));
}


@override
int get hashCode {
  final _this = this as ColorSystemSummary;
  return Object.hash(runtimeType,_this.id,_this.brand,_this.name);
}

@override
String toString() {
  final _this = this as ColorSystemSummary;
  return 'ColorSystemSummary(id: ${_this.id}, brand: ${_this.brand}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $ColorSystemSummaryCopyWith<$Res>  {
  factory $ColorSystemSummaryCopyWith(ColorSystemSummary value, $Res Function(ColorSystemSummary) _then) = _$ColorSystemSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String brand, String name
});




}
/// @nodoc
class _$ColorSystemSummaryCopyWithImpl<$Res>
    implements $ColorSystemSummaryCopyWith<$Res> {
  _$ColorSystemSummaryCopyWithImpl(this._self, this._then);

  final ColorSystemSummary _self;
  final $Res Function(ColorSystemSummary) _then;

/// Create a copy of ColorSystemSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? brand = null,Object? name = null,}) {
  return _then(ColorSystemSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,brand: null == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ColorSystemSummary].
extension ColorSystemSummaryPatterns on ColorSystemSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ColorSystemSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ColorSystemSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ColorSystemSummary value)  $default,){
final _that = this;
switch (_that) {
case _ColorSystemSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ColorSystemSummary value)?  $default,){
final _that = this;
switch (_that) {
case _ColorSystemSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String brand,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ColorSystemSummary() when $default != null:
return $default(_that.id,_that.brand,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String brand,  String name)  $default,) {final _that = this;
switch (_that) {
case _ColorSystemSummary():
return $default(_that.id,_that.brand,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String brand,  String name)?  $default,) {final _that = this;
switch (_that) {
case _ColorSystemSummary() when $default != null:
return $default(_that.id,_that.brand,_that.name);case _:
  return null;

}
}

}

/// @nodoc


class _ColorSystemSummary implements ColorSystemSummary {
  const _ColorSystemSummary({required this.id, required this.brand, required this.name});
  

@override final  String id;
@override final  String brand;
@override final  String name;

/// Create a copy of ColorSystemSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ColorSystemSummaryCopyWith<_ColorSystemSummary> get copyWith => __$ColorSystemSummaryCopyWithImpl<_ColorSystemSummary>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ColorSystemSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,brand,name);
}

@override
String toString() {
    return 'ColorSystemSummary(id: $id, brand: $brand, name: $name)';
}


}

/// @nodoc
abstract mixin class _$ColorSystemSummaryCopyWith<$Res> implements $ColorSystemSummaryCopyWith<$Res> {
  factory _$ColorSystemSummaryCopyWith(_ColorSystemSummary value, $Res Function(_ColorSystemSummary) _then) = __$ColorSystemSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String brand, String name
});




}
/// @nodoc
class __$ColorSystemSummaryCopyWithImpl<$Res>
    implements _$ColorSystemSummaryCopyWith<$Res> {
  __$ColorSystemSummaryCopyWithImpl(this._self, this._then);

  final _ColorSystemSummary _self;
  final $Res Function(_ColorSystemSummary) _then;

/// Create a copy of ColorSystemSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? brand = null,Object? name = null,}) {
  return _then(_ColorSystemSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,brand: null == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
