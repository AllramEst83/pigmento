// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'color_system.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ColorSystem _$ColorSystemFromJson(Map<String, dynamic> json) => _ColorSystem(
  id: json['id'] as String,
  brand: json['brand'] as String,
  name: json['name'] as String,
  medium: json['medium'] as String,
  version: json['version'] as String,
  attribution: json['attribution'] as String,
  items: (json['items'] as List<dynamic>)
      .map((e) => ColorItem.fromJson(e as Map<String, dynamic>))
      .toList(),
  sets: (json['sets'] as List<dynamic>)
      .map((e) => ColorSet.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ColorSystemToJson(_ColorSystem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'brand': instance.brand,
      'name': instance.name,
      'medium': instance.medium,
      'version': instance.version,
      'attribution': instance.attribution,
      'items': instance.items.map((e) => e.toJson()).toList(),
      'sets': instance.sets.map((e) => e.toJson()).toList(),
    };

_ColorItem _$ColorItemFromJson(Map<String, dynamic> json) => _ColorItem(
  code: json['code'] as String,
  name: json['name'] as String,
  hex: json['hex'] as String,
  lightfastness: json['lightfastness'] as String?,
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
);

Map<String, dynamic> _$ColorItemToJson(_ColorItem instance) =>
    <String, dynamic>{
      'code': instance.code,
      'name': instance.name,
      'hex': instance.hex,
      'lightfastness': instance.lightfastness,
      'tags': instance.tags,
    };

_ColorSet _$ColorSetFromJson(Map<String, dynamic> json) => _ColorSet(
  id: json['id'] as String,
  label: json['label'] as String,
  size: (json['size'] as num).toInt(),
  codes: (json['codes'] as List<dynamic>).map((e) => e as String).toList(),
);

Map<String, dynamic> _$ColorSetToJson(_ColorSet instance) => <String, dynamic>{
  'id': instance.id,
  'label': instance.label,
  'size': instance.size,
  'codes': instance.codes,
};
