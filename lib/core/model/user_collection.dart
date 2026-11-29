import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_collection.freezed.dart';
part 'user_collection.g.dart';

/// The pencils a user really owns in one system: a box ([baseSetId]) plus
/// loose singles ([added]) minus lost ones ([removed]).
@freezed
abstract class UserCollection with _$UserCollection {
  const factory UserCollection({
    required String systemId,

    /// The owned box, or null when the user owns only singles.
    String? baseSetId,
    @Default(<String>[]) List<String> added,
    @Default(<String>[]) List<String> removed,
  }) = _UserCollection;

  factory UserCollection.fromJson(Map<String, dynamic> json) =>
      _$UserCollectionFromJson(json);
}

/// A user-measured colour that supersedes the chart hex of one item.
@freezed
abstract class ColorOverride with _$ColorOverride {
  const factory ColorOverride({
    required String systemId,
    required String code,

    /// Measured colour as `#RRGGBB`.
    required String hex,

    /// Where the value came from, e.g. `calibration`.
    required String source,
  }) = _ColorOverride;

  factory ColorOverride.fromJson(Map<String, dynamic> json) =>
      _$ColorOverrideFromJson(json);
}
