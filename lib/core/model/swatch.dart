import '../harmony/harmony_engine.dart' show HarmonyType;

/// Where a swatch was saved from.
enum SwatchSource { photo, harmony, picks }

/// One of the nearest pencils to an entry's colour, captured at save (or
/// re-match) time.
class SwatchCandidate {
  const SwatchCandidate({
    required this.code,
    required this.name,
    required this.hex,
    required this.deltaE,
  });

  final String code;
  final String name;

  /// `#RRGGBB`.
  final String hex;
  final double deltaE;

  Map<String, Object?> toJson() => {
    'code': code,
    'name': name,
    'hex': hex,
    'deltaE': deltaE,
  };

  /// Throws [FormatException] when [json] is not a candidate.
  factory SwatchCandidate.fromJson(Object? json) {
    try {
      final map = json as Map<String, Object?>;
      return SwatchCandidate(
        code: map['code'] as String,
        name: map['name'] as String,
        hex: map['hex'] as String,
        deltaE: (map['deltaE'] as num).toDouble(),
      );
    } on Object catch (e) {
      throw FormatException('Bad swatch candidate: $e');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is SwatchCandidate &&
      other.code == code &&
      other.name == name &&
      other.hex == hex &&
      other.deltaE == deltaE;

  @override
  int get hashCode => Object.hash(code, name, hex, deltaE);

  @override
  String toString() => 'SwatchCandidate($code, $deltaE)';
}

/// One pencil of a swatch. A snapshot: it keeps the code, name and hex it
/// was saved with whatever happens to the collection later.
class SwatchEntry {
  const SwatchEntry({
    required this.code,
    required this.name,
    required this.hex,
    this.originalHex,
    this.note,
    this.candidates = const [],
  });

  final String code;
  final String name;

  /// `#RRGGBB` of the pencil.
  final String hex;

  /// The colour the pencil was matched to (a photo colour or a harmony
  /// target), or null when the pencil was picked directly.
  final String? originalHex;

  /// The user's note, e.g. "for shadows"; never blank.
  final String? note;

  /// The top 3 pencils, best first.
  final List<SwatchCandidate> candidates;

  /// The colour re-matching starts from.
  String get matchHex => originalHex ?? hex;

  SwatchEntry copyWith({
    String? code,
    String? name,
    String? hex,
    String? Function()? note,
    List<SwatchCandidate>? candidates,
  }) => SwatchEntry(
    code: code ?? this.code,
    name: name ?? this.name,
    hex: hex ?? this.hex,
    originalHex: originalHex,
    note: note != null ? note() : this.note,
    candidates: candidates ?? this.candidates,
  );

  @override
  bool operator ==(Object other) =>
      other is SwatchEntry &&
      other.code == code &&
      other.name == name &&
      other.hex == hex &&
      other.originalHex == originalHex &&
      other.note == note &&
      _listEquals(other.candidates, candidates);

  @override
  int get hashCode => Object.hash(
    code,
    name,
    hex,
    originalHex,
    note,
    Object.hashAll(candidates),
  );

  @override
  String toString() => 'SwatchEntry($code, $hex, $originalHex, $note)';
}

/// A named, saved set of pencils.
class Swatch {
  const Swatch({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.systemId,
    required this.source,
    this.harmonyType,
    this.thumbnail,
    this.entries = const [],
  });

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The colour system the entries belong to.
  final String systemId;
  final SwatchSource source;

  /// The harmony of a [SwatchSource.harmony] swatch.
  final HarmonyType? harmonyType;

  /// File name of the swatch's own photo thumbnail, or null.
  final String? thumbnail;

  final List<SwatchEntry> entries;

  @override
  bool operator ==(Object other) =>
      other is Swatch &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.systemId == systemId &&
      other.source == source &&
      other.harmonyType == harmonyType &&
      other.thumbnail == thumbnail &&
      _listEquals(other.entries, entries);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    createdAt,
    updatedAt,
    systemId,
    source,
    harmonyType,
    thumbnail,
    Object.hashAll(entries),
  );

  @override
  String toString() => 'Swatch($id, $name, ${entries.length} entries)';
}

/// The codes of [swatch]'s entries that are not owned: only when the swatch
/// belongs to [activeSystemId], those missing from [ownedCodes].
Set<String> notOwnedCodes(
  Swatch swatch,
  String? activeSystemId,
  Set<String> ownedCodes,
) {
  if (activeSystemId == null || swatch.systemId != activeSystemId) {
    return const {};
  }
  return {
    for (final e in swatch.entries)
      if (!ownedCodes.contains(e.code)) e.code,
  };
}

/// Whether [swatch] matches the search [query]: its name, or an entry's
/// code or name, contains it, ignoring case. A blank query matches all.
bool swatchMatchesQuery(Swatch swatch, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  if (swatch.name.toLowerCase().contains(q)) return true;
  return swatch.entries.any(
    (e) => e.code.toLowerCase().contains(q) || e.name.toLowerCase().contains(q),
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
