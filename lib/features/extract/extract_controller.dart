import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/color/ciede2000.dart';
import '../../core/color/color_item_color.dart';
import '../../core/color/oklab.dart';
import '../../core/extraction/extraction_constants.dart';
import '../../core/extraction/extractor.dart';
import '../../core/extraction/normalize.dart';
import '../../core/matching/match_thresholds.dart' show lowChromaLimit;
import '../../core/matching/matcher.dart';
import '../../core/model/color_system.dart';
import '../../core/value/value_study.dart';
import '../pencils/collection_providers.dart';
import 'extract_store.dart';
import 'photo_loader.dart';
import 'photo_source.dart';

/// Colour count of a fresh extract.
const int defaultColorCount = 6;

/// How the swatch strip is ordered.
enum ExtractSort { prominence, lightness, hue, penNumber }

/// The user's extraction settings; stored with the last photo.
class ExtractSettings {
  const ExtractSettings({
    this.count = defaultColorCount,
    this.mode = ExtractionMode.dominant,
    this.mood = Mood.original,
    this.locked = const [],
    this.whiteBalance,
    this.sort = ExtractSort.prominence,
    this.valueCheck = false,
    this.valueStudy = false,
    this.valueBands = defaultValueBands,
  });

  final int count;
  final ExtractionMode mode;
  final Mood mood;

  /// Locked colours (photo colours before the mood shift). They survive
  /// re-extraction unchanged.
  final List<OkLab> locked;

  /// Normalised neutral spot to white balance on, or null.
  final (double, double)? whiteBalance;
  final ExtractSort sort;
  final bool valueCheck;

  /// Whether the value study replaces the photo and strip.
  final bool valueStudy;

  /// Band count of the value study ([minValueBands]..[maxValueBands]).
  final int valueBands;

  ExtractSettings copyWith({
    int? count,
    ExtractionMode? mode,
    Mood? mood,
    List<OkLab>? locked,
    (double, double)? Function()? whiteBalance,
    ExtractSort? sort,
    bool? valueCheck,
    bool? valueStudy,
    int? valueBands,
  }) => ExtractSettings(
    count: count ?? this.count,
    mode: mode ?? this.mode,
    mood: mood ?? this.mood,
    locked: locked ?? this.locked,
    whiteBalance: whiteBalance != null ? whiteBalance() : this.whiteBalance,
    sort: sort ?? this.sort,
    valueCheck: valueCheck ?? this.valueCheck,
    valueStudy: valueStudy ?? this.valueStudy,
    valueBands: valueBands ?? this.valueBands,
  );

  ExtractionRequest toRequest() => ExtractionRequest(
    count: count,
    mode: mode,
    mood: mood,
    locked: locked,
    whiteBalance: whiteBalance,
  );

  bool isLocked(OkLab color) => locked.any((c) => sameLab(c, color));

  Map<String, Object?> toJson() => {
    'version': 1,
    'count': count,
    'mode': mode.name,
    'mood': mood.name,
    'locked': [
      for (final c in locked) [c.l, c.a, c.b],
    ],
    'whiteBalance': whiteBalance == null
        ? null
        : [whiteBalance!.$1, whiteBalance!.$2],
    'sort': sort.name,
    'valueCheck': valueCheck,
    'valueStudy': valueStudy,
    'valueBands': valueBands,
  };

  /// Throws [FormatException] when [json] is not valid settings.
  factory ExtractSettings.fromJson(Map<String, Object?> json) {
    try {
      final count = json['count'] as int;
      final locked = [
        for (final c in json['locked'] as List)
          OkLab(
            ((c as List)[0] as num).toDouble(),
            (c[1] as num).toDouble(),
            (c[2] as num).toDouble(),
          ),
      ];
      final wb = json['whiteBalance'] as List?;
      final whiteBalance = wb == null
          ? null
          : ((wb[0] as num).toDouble(), (wb[1] as num).toDouble());
      // Optional: settings stored before the value study lack these.
      final valueBands = json['valueBands'] as int? ?? defaultValueBands;
      if (valueBands < minValueBands || valueBands > maxValueBands) {
        throw const FormatException('Value bands out of range');
      }
      if (count < minColorCount ||
          count > maxColorCount ||
          locked.length > count ||
          (whiteBalance != null &&
              !(whiteBalance.$1 >= 0 &&
                  whiteBalance.$1 <= 1 &&
                  whiteBalance.$2 >= 0 &&
                  whiteBalance.$2 <= 1))) {
        throw const FormatException('Settings out of range');
      }
      return ExtractSettings(
        count: count,
        mode: ExtractionMode.values.byName(json['mode'] as String),
        mood: Mood.values.byName(json['mood'] as String),
        locked: locked,
        whiteBalance: whiteBalance,
        sort: ExtractSort.values.byName(json['sort'] as String),
        valueCheck: json['valueCheck'] as bool,
        valueStudy: json['valueStudy'] as bool? ?? false,
        valueBands: valueBands,
      );
    } on FormatException {
      rethrow;
    } on Object catch (e) {
      throw FormatException('Bad extract settings: $e');
    }
  }
}

/// Exact equality of two OKLab colours (locked colours come back from the
/// engine unchanged, and JSON round-trips doubles exactly).
bool sameLab(OkLab a, OkLab b) => a.l == b.l && a.a == b.a && a.b == b.b;

/// The photo being extracted from.
class ExtractPhoto {
  const ExtractPhoto({required this.display, required this.image});

  /// Upright photo for display (long side ≤ 1024).
  final ui.Image display;

  /// The normalised image every re-extraction reuses.
  final NormalizedImage image;
}

class ExtractState {
  const ExtractState({
    this.photo,
    this.settings = const ExtractSettings(),
    this.result,
    this.swaps = const {},
    this.busy = false,
    this.pickingWhiteBalance = false,
    this.extractFailures = 0,
  });

  final ExtractPhoto? photo;
  final ExtractSettings settings;
  final ExtractionResult? result;

  /// Pencil chosen instead of the best match, by colour index in [result].
  /// Kept until re-extraction or a palette change.
  final Map<int, String> swaps;

  /// True while a photo is loading or colours are being extracted.
  final bool busy;

  /// True while the next photo tap picks the white-balance spot.
  final bool pickingWhiteBalance;

  /// How many extractions have failed; the screen shows a snackbar when it
  /// goes up.
  final int extractFailures;

  ExtractState copyWith({
    ExtractPhoto? photo,
    ExtractSettings? settings,
    ExtractionResult? Function()? result,
    Map<int, String>? swaps,
    bool? busy,
    bool? pickingWhiteBalance,
    int? extractFailures,
  }) => ExtractState(
    photo: photo ?? this.photo,
    settings: settings ?? this.settings,
    result: result != null ? result() : this.result,
    swaps: swaps ?? this.swaps,
    busy: busy ?? this.busy,
    pickingWhiteBalance: pickingWhiteBalance ?? this.pickingWhiteBalance,
    extractFailures: extractFailures ?? this.extractFailures,
  );
}

/// What came of picking a photo.
enum PickOutcome { picked, cancelled, unreadable, denied }

/// What came of tapping the photo.
enum TapOutcome { added, whiteBalanced, overLimit, ignored }

final extractControllerProvider =
    NotifierProvider<ExtractController, ExtractState>(ExtractController.new);

/// Runs [extractFromImage] on an isolate. Top-level so the closure only
/// captures its arguments.
Future<ExtractionResult> extractInBackground(
  NormalizedImage image,
  ExtractionRequest request,
) => Isolate.run(() => extractFromImage(image, request));

/// How extractions are run; tests can make them fail.
final extractionRunnerProvider =
    Provider<
      Future<ExtractionResult> Function(NormalizedImage, ExtractionRequest)
    >((ref) => extractInBackground);

class ExtractController extends Notifier<ExtractState> {
  int _generation = 0;

  /// Bumped by every pick; a load whose token is stale is dropped.
  int _pickToken = 0;
  Future<void>? _restore;
  final Set<Future<void>> _work = {};

  /// Extractions in flight.
  int _extracting = 0;

  /// Store writes run one after another, in call order.
  Future<void> _saves = Future.value();

  /// [photoIdOf] the stored photo; saved settings carry it.
  String? _photoId;

  /// The displayed photo, disposed when replaced or on dispose.
  ui.Image? _display;

  /// What [clear] removed, kept until [undoClear], [discardClear] or the
  /// next photo; null when there is nothing to undo.
  _ClearedExtract? _cleared;
  int _clearCount = 0;

  @override
  ExtractState build() {
    ref.listen(activePaletteProvider, (previous, next) {
      if (!identical(previous?.value, next.value) && state.swaps.isNotEmpty) {
        state = state.copyWith(swaps: const {});
      }
    });
    ref.onDispose(() {
      _display?.dispose();
      _cleared?.state.photo?.display.dispose();
    });
    return const ExtractState();
  }

  /// Completes once no photo load, restore, extraction or store write is in
  /// flight.
  Future<void> get idle async {
    while (_work.isNotEmpty) {
      await Future.wait(_work.toList());
    }
  }

  /// Whether a photo load, restore, extraction or store write is in
  /// flight (what [idle] waits for).
  bool get hasPendingWork => _work.isNotEmpty;

  Future<T> _track<T>(Future<T> future) {
    final done = future.then<void>((_) {}, onError: (_) {});
    _work.add(done);
    done.whenComplete(() => _work.remove(done));
    return future;
  }

  /// Queues a store write; failures are ignored (the extract still works,
  /// it just won't reopen).
  void _enqueueSave(Future<void> Function(ExtractStore store) write) {
    final store = ref.read(extractStoreProvider);
    final next = _saves.then((_) => write(store)).catchError((Object _) {});
    _saves = next;
    _track(next);
  }

  /// Saves the settings as they are when the write runs.
  void _saveSettings() => _enqueueSave((store) async {
    if (!ref.mounted || state.photo == null) return;
    await store.saveSettings({...state.settings.toJson(), 'photoId': _photoId});
  });

  /// Reopens the last extract, once: a photo the picker recovered after
  /// Android killed the app, else the stored extract. Missing or unreadable
  /// files leave the empty state.
  Future<void> restore() => _restore ??= _track(_doRestore());

  Future<void> _doRestore() async {
    final token = _pickToken;
    final source = ref.read(photoSourceProvider);
    try {
      final lost = await source.retrieveLost();
      if (lost != null && ref.mounted && token == _pickToken) {
        await _loadNew(await source.read(lost), ++_pickToken);
        return;
      }
    } on Object {
      // Nothing recoverable: fall back to the stored extract.
    }
    if (!ref.mounted || token != _pickToken) return;

    final stored = await ref.read(extractStoreProvider).load();
    if (stored == null || !ref.mounted) return;
    ExtractSettings settings;
    try {
      settings = ExtractSettings.fromJson(stored.settings);
    } on FormatException {
      return;
    }
    final id = photoIdOf(stored.photo);
    if (stored.settings['photoId'] != id) {
      // Settings of another photo: keep only the photo-independent parts.
      settings = settings.copyWith(locked: const [], whiteBalance: () => null);
    }
    final LoadedPhoto loaded;
    try {
      loaded = await ref
          .read(photoLoaderProvider)
          .load(stored.photo, encodeCopy: false);
    } on PhotoDecodeException {
      return;
    }
    if (!ref.mounted || token != _pickToken) {
      loaded.display.dispose();
      return;
    }
    _photoId = id;
    _setPhoto(loaded, settings);
    await _extract();
  }

  void _setPhoto(LoadedPhoto loaded, ExtractSettings settings) {
    discardClear();
    final old = _display;
    _display = loaded.display;
    state = ExtractState(
      photo: ExtractPhoto(display: loaded.display, image: loaded.normalized),
      settings: settings,
      busy: true,
      extractFailures: state.extractFailures,
    );
    old?.dispose();
  }

  /// Picks a photo from [origin], lets the user crop it (a cancelled crop
  /// keeps the whole photo), decodes it and extracts its colours. Any
  /// failure on the way is [PickOutcome.unreadable].
  Future<PickOutcome> pick(PhotoOrigin origin) => _track(_doPick(origin));

  Future<PickOutcome> _doPick(PhotoOrigin origin) async {
    final token = ++_pickToken;
    final source = ref.read(photoSourceProvider);
    final Uint8List bytes;
    try {
      final path = await source.pick(origin);
      if (path == null || !ref.mounted) return PickOutcome.cancelled;
      final cropped = await source.crop(path);
      if (!ref.mounted) return PickOutcome.cancelled;
      bytes = await source.read(cropped ?? path);
    } on PhotoAccessDenied {
      return PickOutcome.denied;
    } on Object {
      return PickOutcome.unreadable;
    }
    if (!ref.mounted || token != _pickToken) return PickOutcome.cancelled;
    return _loadNew(bytes, token);
  }

  /// Decodes [bytes] as a new photo, stores it and extracts its colours.
  Future<PickOutcome> _loadNew(Uint8List bytes, int token) async {
    state = state.copyWith(busy: true);
    final LoadedPhoto loaded;
    try {
      loaded = await ref.read(photoLoaderProvider).load(bytes);
    } on Object {
      if (ref.mounted && token == _pickToken) {
        state = state.copyWith(busy: _extracting > 0);
      }
      return PickOutcome.unreadable;
    }
    if (!ref.mounted || token != _pickToken) {
      // A newer pick replaced this one.
      loaded.display.dispose();
      return PickOutcome.cancelled;
    }
    // A new photo: per-photo choices reset, preferences stay.
    final settings = state.settings.copyWith(
      locked: const [],
      whiteBalance: () => null,
    );
    final stored = loaded.stored!;
    _photoId = photoIdOf(stored);
    _setPhoto(loaded, settings);
    _enqueueSave((store) => store.savePhoto(stored));
    _saveSettings();
    await _extract();
    return PickOutcome.picked;
  }

  /// Re-extracts from the kept normalised image with the current settings.
  /// A failure clears the busy flag and counts in
  /// [ExtractState.extractFailures].
  Future<void> _extract() {
    final photo = state.photo;
    if (photo == null) return Future.value();
    final generation = ++_generation;
    state = state.copyWith(busy: true);
    final request = state.settings.toRequest();
    final run = ref.read(extractionRunnerProvider);
    _extracting++;
    return _track(() async {
      try {
        final result = await run(photo.image, request);
        if (!ref.mounted || generation != _generation) return;
        state = state.copyWith(
          result: () => result,
          swaps: const {},
          busy: false,
        );
      } on Object {
        if (!ref.mounted || generation != _generation) return;
        state = state.copyWith(
          busy: false,
          extractFailures: state.extractFailures + 1,
        );
      } finally {
        _extracting--;
      }
    }());
  }

  void _updateSettings(ExtractSettings settings, {required bool extract}) {
    state = state.copyWith(settings: settings);
    _saveSettings();
    if (extract) _extract();
  }

  /// Sets the colour count. Returns false (and changes nothing) when more
  /// colours are locked than [count].
  bool setCount(int count) {
    final c = count.clamp(minColorCount, maxColorCount);
    if (c == state.settings.count) return true;
    if (state.settings.locked.length > c) return false;
    _updateSettings(state.settings.copyWith(count: c), extract: true);
    return true;
  }

  void setMode(ExtractionMode mode) {
    if (mode == state.settings.mode) return;
    _updateSettings(state.settings.copyWith(mode: mode), extract: true);
  }

  void setMood(Mood mood) {
    if (mood == state.settings.mood) return;
    _updateSettings(state.settings.copyWith(mood: mood), extract: true);
  }

  void setSort(ExtractSort sort) {
    if (sort == state.settings.sort) return;
    _updateSettings(state.settings.copyWith(sort: sort), extract: false);
  }

  void setValueCheck(bool on) {
    if (on == state.settings.valueCheck) return;
    _updateSettings(state.settings.copyWith(valueCheck: on), extract: false);
  }

  void setValueStudy(bool on) {
    if (on == state.settings.valueStudy) return;
    _updateSettings(state.settings.copyWith(valueStudy: on), extract: false);
  }

  /// Sets the value study's band count, clamped to
  /// [minValueBands]..[maxValueBands].
  void setValueBands(int count) {
    final c = count.clamp(minValueBands, maxValueBands);
    if (c == state.settings.valueBands) return;
    _updateSettings(state.settings.copyWith(valueBands: c), extract: false);
  }

  /// Whether [undoClear] can bring back a cleared extract.
  bool get canUndoClear => _cleared != null;

  /// Returns to the empty state: the photo, its colours and matches go, and
  /// the stored extract is deleted so it does not reopen after a restart.
  /// Preferences (count, mode, mood, sort, value settings) stay; per-photo
  /// choices (locks, white balance) go. Saved swatches are not touched.
  /// [undoClear] brings it back until the next photo or [discardClear].
  /// Returns the id of this clear (for [discardClear]), or null when there
  /// was nothing to clear.
  int? clear() {
    if (state.photo == null) return null;
    discardClear();
    // Drop any load or extraction still in flight for the cleared photo.
    _pickToken++;
    _generation++;
    final cleared = _ClearedExtract(
      id: ++_clearCount,
      state: state,
      photoId: _photoId,
    );
    _cleared = cleared;
    _display = null;
    _photoId = null;
    state = ExtractState(
      settings: state.settings.copyWith(
        locked: const [],
        whiteBalance: () => null,
      ),
      extractFailures: state.extractFailures,
    );
    _enqueueSave((store) async {
      // Keep the stored photo's bytes so an undo can store it again.
      cleared.stored = await store.load();
      await store.clear();
    });
    return cleared.id;
  }

  /// Brings back the extract [clear] removed, as it was, and stores it
  /// again. Does nothing when there is nothing to undo.
  void undoClear() {
    final cleared = _cleared;
    if (cleared == null || state.photo != null) return;
    _cleared = null;
    _display = cleared.state.photo?.display;
    _photoId = cleared.photoId;
    state = cleared.state.copyWith(
      busy: false,
      pickingWhiteBalance: false,
      extractFailures: state.extractFailures,
    );
    _enqueueSave((store) async {
      final stored = cleared.stored;
      if (stored == null || !ref.mounted || _cleared != null) return;
      await store.savePhoto(stored.photo);
    });
    _saveSettings();
    // Cleared mid-extraction: that result was dropped, so extract again.
    if (state.result == null) _extract();
  }

  /// Forgets the extract [clear] removed, so it can no longer be undone.
  /// With [id], only when it is still that clear's extract.
  void discardClear([int? id]) {
    final cleared = _cleared;
    if (cleared == null || (id != null && id != cleared.id)) return;
    _cleared = null;
    final display = cleared.state.photo?.display;
    if (display != null && !identical(display, _display)) display.dispose();
  }

  /// Arms (or disarms) picking the white-balance spot with the next tap.
  void setPickingWhiteBalance(bool on) =>
      state = state.copyWith(pickingWhiteBalance: on);

  void clearWhiteBalance() {
    if (state.settings.whiteBalance == null) return;
    _updateSettings(
      state.settings.copyWith(whiteBalance: () => null),
      extract: true,
    );
  }

  /// Locks the colours at [indices] of the result, or unlocks them when they
  /// are all locked already.
  void toggleLock(List<int> indices) {
    final result = state.result;
    if (result == null) return;
    final colors = [for (final i in indices) result.colors[i].original];
    final settings = state.settings;
    final allLocked = colors.every(settings.isLocked);
    final locked = allLocked
        ? [
            for (final c in settings.locked)
              if (!colors.any((x) => sameLab(x, c))) c,
          ]
        : [
            ...settings.locked,
            for (final c in colors)
              if (!settings.isLocked(c)) c,
          ];
    _updateSettings(settings.copyWith(locked: locked), extract: false);
  }

  /// Shows pencil [code] for the colours at [indices] instead of their best
  /// match.
  void swap(List<int> indices, String code) {
    state = state.copyWith(
      swaps: {...state.swaps, for (final i in indices) i: code},
    );
  }

  /// The colour a pick at the normalised spot ([x], [y]) adds, with the
  /// current white balance applied: from [fine] full-resolution pixels when
  /// given (aiming with the magnifier), else from the normalised image. Null
  /// without a photo or on a transparent spot.
  OkLab? colorAt(double x, double y, {RgbaPixels? fine}) {
    final photo = state.photo;
    if (photo == null) return null;
    x = x.clamp(0.0, 1.0);
    y = y.clamp(0.0, 1.0);
    final wb = state.settings.whiteBalance;
    if (fine != null) {
      final gains = wb == null
          ? null
          : whiteBalanceGains(photo.image, wb.$1, wb.$2);
      return fine.sample(x, y, gains: gains);
    }
    final image = wb == null
        ? photo.image
        : whiteBalance(photo.image, wb.$1, wb.$2);
    return sampleAt(image, x, y);
  }

  /// Handles a tap (or a magnifier release) at the normalised spot ([x],
  /// [y]) of the photo: picks the white-balance spot when armed, else adds
  /// that exact spot as a locked colour, sampled from [fine] when given (see
  /// [colorAt]).
  TapOutcome tapPhoto(double x, double y, {RgbaPixels? fine}) {
    final photo = state.photo;
    if (photo == null) return TapOutcome.ignored;
    x = x.clamp(0.0, 1.0);
    y = y.clamp(0.0, 1.0);
    final settings = state.settings;
    if (state.pickingWhiteBalance) {
      state = state.copyWith(pickingWhiteBalance: false);
      _updateSettings(
        settings.copyWith(whiteBalance: () => (x, y)),
        extract: true,
      );
      return TapOutcome.whiteBalanced;
    }
    if (settings.locked.length >= settings.count) return TapOutcome.overLimit;
    final color = colorAt(x, y, fine: fine);
    if (color == null) return TapOutcome.ignored;
    _updateSettings(
      settings.copyWith(locked: [...settings.locked, color]),
      extract: true,
    );
    return TapOutcome.added;
  }
}

/// An extract removed by [ExtractController.clear], kept for undo.
class _ClearedExtract {
  _ClearedExtract({
    required this.id,
    required this.state,
    required this.photoId,
  });

  final int id;
  final ExtractState state;
  final String? photoId;

  /// The stored photo and settings, read just before they were deleted.
  StoredExtract? stored;
}

/// One swatch of the strip: a pencil and the photo colours it stands for.
class ExtractSwatch {
  const ExtractSwatch({
    required this.number,
    required this.colorIndices,
    required this.colors,
    required this.pencil,
    required this.candidates,
    required this.locked,
    this.nextBest,
  });

  /// 1-based position in the strip; the photo markers show it.
  final int number;

  /// Indices into the extraction result, in strip order.
  final List<int> colorIndices;
  final List<ExtractedColor> colors;

  /// The pencil shown (the best match unless swapped); null for an empty
  /// palette.
  final MatchCandidate? pencil;

  /// The top 3 pencils for the first colour.
  final List<MatchCandidate> candidates;

  /// Whether every colour of the swatch is locked.
  final bool locked;

  /// For a swatch with several photo colours: the second colour's next-best
  /// pencil not used by any swatch, which splits it off.
  final MatchCandidate? nextBest;
}

/// Where a colour sits on the photo and which swatch number it has.
class ExtractMarker {
  const ExtractMarker({
    required this.x,
    required this.y,
    required this.number,
    required this.color,
  });

  final double x;
  final double y;
  final int number;
  final OkLab color;
}

class ExtractView {
  const ExtractView({this.swatches = const [], this.markers = const []});

  final List<ExtractSwatch> swatches;
  final List<ExtractMarker> markers;
}

/// The current result matched to the active palette, sorted and with
/// duplicate pencils merged. Updates live when the palette changes.
final extractViewProvider = Provider<ExtractView>((ref) {
  final state = ref.watch(extractControllerProvider);
  final palette = ref.watch(activePaletteProvider).value ?? const <ColorItem>[];
  final result = state.result;
  if (result == null) return const ExtractView();
  return buildExtractView(
    result: result,
    palette: palette,
    settings: state.settings,
    swaps: state.swaps,
  );
});

/// Matches, sorts and groups [result]; see [extractViewProvider].
ExtractView buildExtractView({
  required ExtractionResult result,
  required List<ColorItem> palette,
  required ExtractSettings settings,
  Map<int, String> swaps = const {},
}) {
  final matcher = Matcher(palette);
  final paletteIndex = {for (final (i, p) in palette.indexed) p.code: i};
  final colors = result.colors;
  final labs = [for (final c in colors) c.shifted.toLab()];
  final top = [
    for (final lab in labs)
      palette.isEmpty
          ? const <MatchCandidate>[]
          : matcher.match(lab, count: 3).candidates,
  ];

  MatchCandidate? chosen(int i) {
    final code = swaps[i];
    if (code != null) {
      for (final c in top[i]) {
        if (c.item.code == code) return c;
      }
      final index = paletteIndex[code];
      if (index != null) {
        final item = palette[index];
        return MatchCandidate(item, ciede2000(labs[i], item.lab));
      }
    }
    return top[i].firstOrNull;
  }

  final pencils = [for (var i = 0; i < colors.length; i++) chosen(i)];

  double sortKey(int i) => switch (settings.sort) {
    ExtractSort.prominence => i.toDouble(),
    // Lightest first.
    ExtractSort.lightness => -colors[i].shifted.l,
    ExtractSort.hue => () {
      final lch = colors[i].shifted.toOkLch();
      // Near-neutrals after every hue.
      return lch.c < lowChromaLimit ? 1000 + lch.l : lch.h;
    }(),
    ExtractSort.penNumber =>
      (paletteIndex[pencils[i]?.item.code] ?? palette.length).toDouble(),
  };

  final order = [for (var i = 0; i < colors.length; i++) i]
    ..sort((a, b) {
      final c = sortKey(a).compareTo(sortKey(b));
      return c != 0 ? c : a.compareTo(b);
    });

  // Group colours that show the same pencil, in strip order.
  final groups = <List<int>>[];
  final groupOf = <String, List<int>>{};
  for (final i in order) {
    final code = pencils[i]?.item.code;
    final existing = code == null ? null : groupOf[code];
    if (existing != null) {
      existing.add(i);
    } else {
      final g = [i];
      groups.add(g);
      if (code != null) groupOf[code] = g;
    }
  }

  final used = {for (final p in pencils) ?p?.item.code};
  final swatches = <ExtractSwatch>[];
  final markers = <ExtractMarker>[];
  for (final (n, g) in groups.indexed) {
    MatchCandidate? nextBest;
    if (g.length > 1) {
      for (final c in matcher.rank(labs[g[1]])) {
        if (!used.contains(c.item.code)) {
          nextBest = c;
          break;
        }
      }
    }
    swatches.add(
      ExtractSwatch(
        number: n + 1,
        colorIndices: List.unmodifiable(g),
        colors: [for (final i in g) colors[i]],
        pencil: pencils[g.first],
        candidates: top[g.first],
        locked: g.every((i) => settings.isLocked(colors[i].original)),
        nextBest: nextBest,
      ),
    );
    for (final i in g) {
      markers.add(
        ExtractMarker(
          x: colors[i].x,
          y: colors[i].y,
          number: n + 1,
          color: colors[i].shifted,
        ),
      );
    }
  }
  return ExtractView(swatches: swatches, markers: markers);
}

/// The value bands of the current photo, while the value study is on (null
/// when it is off or there is no photo). Recomputed only when the photo or
/// band count changes.
final valueBandsProvider = Provider<List<ValueBand>?>((ref) {
  final photo = ref.watch(extractControllerProvider.select((s) => s.photo));
  final on = ref.watch(
    extractControllerProvider.select((s) => s.settings.valueStudy),
  );
  final count = ref.watch(
    extractControllerProvider.select((s) => s.settings.valueBands),
  );
  if (!on || photo == null) return null;
  return computeImageValueBands(photo.image, count);
});

/// The value study: each band with its owned pencil from the active
/// palette. Null while the study is off or there is no photo. Updates live
/// when the palette changes.
final valueStudyProvider = Provider<List<ValueStudyBand>?>((ref) {
  final bands = ref.watch(valueBandsProvider);
  if (bands == null) return null;
  final palette = ref.watch(activePaletteProvider).value ?? const <ColorItem>[];
  return mapBandPencils(bands, palette);
});
