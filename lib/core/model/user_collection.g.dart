// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_collection.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserCollection _$UserCollectionFromJson(Map<String, dynamic> json) =>
    _UserCollection(
      systemId: json['systemId'] as String,
      baseSetId: json['baseSetId'] as String?,
      added:
          (json['added'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const <String>[],
      removed:
          (json['removed'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$UserCollectionToJson(_UserCollection instance) =>
    <String, dynamic>{
      'systemId': instance.systemId,
      'baseSetId': instance.baseSetId,
      'added': instance.added,
      'removed': instance.removed,
    };

_ColorOverride _$ColorOverrideFromJson(Map<String, dynamic> json) =>
    _ColorOverride(
      systemId: json['systemId'] as String,
      code: json['code'] as String,
      hex: json['hex'] as String,
      source: json['source'] as String,
    );

Map<String, dynamic> _$ColorOverrideToJson(_ColorOverride instance) =>
    <String, dynamic>{
      'systemId': instance.systemId,
      'code': instance.code,
      'hex': instance.hex,
      'source': instance.source,
    };
