import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/color/color_item_color.dart';
import '../../core/harmony/harmony_engine.dart';
import '../../core/matching/matcher.dart';
import '../../core/model/color_system.dart';
import '../../core/wheel/wheel_layout.dart';
import '../../data/settings/settings_repository.dart';
import '../pencils/collection_providers.dart';

/// The grouping chosen on the chip row.
final wheelGroupingProvider =
    NotifierProvider<WheelGroupingNotifier, WheelGrouping>(
      WheelGroupingNotifier.new,
    );

class WheelGroupingNotifier extends Notifier<WheelGrouping> {
  @override
  WheelGrouping build() => WheelGrouping.hueFamily;

  void set(WheelGrouping value) => state = value;
}

/// The grouping actually laid out: owned/missing falls back to hue family
/// while show-all is off (its chip is hidden then).
final effectiveWheelGroupingProvider = Provider<WheelGrouping>((ref) {
  final grouping = ref.watch(wheelGroupingProvider);
  if (grouping == WheelGrouping.ownedMissing && !ref.watch(showAllProvider)) {
    return WheelGrouping.hueFamily;
  }
  return grouping;
});

/// Hue rings or value rings.
final wheelRingModeProvider = NotifierProvider<WheelRingModeNotifier, RingMode>(
  WheelRingModeNotifier.new,
);

class WheelRingModeNotifier extends Notifier<RingMode> {
  @override
  RingMode build() => RingMode.hue;

  void set(RingMode value) => state = value;
}

/// The box chip chosen for the by-box grouping, or null for the default.
final wheelBoxProvider = NotifierProvider<WheelBoxNotifier, String?>(
  WheelBoxNotifier.new,
);

class WheelBoxNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? setId) => state = setId;
}

/// The box highlighted by the by-box grouping: the chosen chip if the active
/// system has it, else the owned box, else the system's first box.
final effectiveWheelBoxProvider = Provider<ColorSet?>((ref) {
  final system = ref.watch(activeSystemProvider).value;
  if (system == null || system.sets.isEmpty) return null;
  final chosen = ref.watch(wheelBoxProvider);
  final owned = ref.watch(userCollectionProvider).value?.baseSetId;
  return system.sets.where((s) => s.id == chosen).firstOrNull ??
      system.sets.where((s) => s.id == owned).firstOrNull ??
      system.sets.first;
});

/// The wheel geometry. Rebuilt only when the palette, grouping, ring mode,
/// show-all, box or wheel model changes; never on rotation.
final wheelLayoutProvider = Provider<AsyncValue<WheelLayout>>((ref) {
  final palette = ref.watch(activePaletteProvider);
  final modelValue = ref.watch(wheelModelProvider);
  final showAll = ref.watch(showAllProvider);
  final grouping = ref.watch(effectiveWheelGroupingProvider);
  final ringMode = ref.watch(wheelRingModeProvider);

  if (palette case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  final items = palette.value;
  if (items == null) return const AsyncLoading();
  // Wait for the stored model rather than laying out twice at start-up.
  final WheelModel model;
  switch (modelValue) {
    case AsyncValue(:final value?):
      model = value;
    case AsyncError():
      model = SettingsRepository.defaultWheelModel;
    default:
      return const AsyncLoading();
  }

  final system = showAll || grouping == WheelGrouping.byBox
      ? ref.watch(activeSystemProvider).value
      : null;
  var missing = const <ColorItem>[];
  if (showAll && system != null) {
    final owned = {for (final i in items) i.code};
    missing = [
      for (final i in system.items)
        if (!owned.contains(i.code)) i,
    ];
  }
  final box = grouping == WheelGrouping.byBox
      ? ref.watch(effectiveWheelBoxProvider)
      : null;

  return AsyncData(
    WheelLayout.build(
      palette: items,
      missing: missing,
      grouping: grouping,
      ringMode: ringMode,
      model: model,
      boxCodes: box?.codes.toSet(),
      systemOrder: missing.isEmpty
          ? null
          : [for (final i in system!.items) i.code],
    ),
  );
});

/// How far the wheel is turned, in degrees clockwise. The spin controller
/// animates it; change it only through [WheelRotationNotifier.set].
///
/// When the layout changes, the selection stays on the same pencil if it is
/// still on the ring; otherwise it moves to the slot nearest the pointer.
final wheelRotationProvider = NotifierProvider<WheelRotationNotifier, double>(
  WheelRotationNotifier.new,
);

class WheelRotationNotifier extends Notifier<double> {
  @override
  double build() {
    // Notifiers are recreated on rebuild, so the last layout and rotation
    // live in a holder that survives it.
    final memo = ref.read(_rotationMemoProvider);
    final layout = ref.watch(wheelLayoutProvider).value;
    final previous = memo.layout;
    if (layout == null || identical(layout, previous)) return memo.rotation;
    memo.layout = layout;
    if (layout.outer.isEmpty) return memo.rotation;

    final code = previous?.selectedSlot(memo.rotation)?.item.code;
    final index =
        (code == null ? null : layout.indexOfCode(code)) ??
        layout.selectedIndex(memo.rotation)!;
    return memo.rotation = layout.rotationFor(index);
  }

  /// Turns the wheel. Any actual turn ends a neutral-tap selection.
  void set(double degrees) {
    ref.read(_rotationMemoProvider).rotation = degrees;
    if (degrees == state) return;
    state = degrees;
    ref.read(wheelNeutralSelectionProvider.notifier).clear();
  }

  /// Selects pencil [code]: rotates its outer slot under the pointer, or
  /// selects it as a neutral. Returns false when the layout is not ready or
  /// the pencil is not on the wheel.
  bool selectPencil(String code) {
    // Reading state first brings the memo up to date with the layout.
    state;
    final layout = ref.read(wheelLayoutProvider).value;
    if (layout == null) return false;
    final index = layout.indexOfCode(code);
    if (index != null) {
      set(layout.rotationFor(index));
      ref.read(wheelNeutralSelectionProvider.notifier).clear();
      return true;
    }
    for (final slot in layout.neutrals) {
      if (slot.item.code == code) {
        ref.read(wheelNeutralSelectionProvider.notifier).select(slot);
        return true;
      }
    }
    return false;
  }
}

class _RotationMemo {
  WheelLayout? layout;
  double rotation = 0;
}

final _rotationMemoProvider = Provider<_RotationMemo>((ref) => _RotationMemo());

/// A neutral the user tapped, selected until the wheel next turns or the
/// layout changes.
final wheelNeutralSelectionProvider =
    NotifierProvider<WheelNeutralSelectionNotifier, WheelSlot?>(
      WheelNeutralSelectionNotifier.new,
    );

class WheelNeutralSelectionNotifier extends Notifier<WheelSlot?> {
  @override
  WheelSlot? build() {
    ref.watch(wheelLayoutProvider);
    return null;
  }

  /// Selects [slot], which must be one of the current layout's neutrals.
  void select(WheelSlot slot) => state = slot;

  void clear() {
    if (state != null) state = null;
  }
}

/// The selection: a tapped neutral, else the outer slot under the pointer;
/// null when there is neither.
final wheelSelectionProvider = Provider<WheelSlot?>((ref) {
  final neutral = ref.watch(wheelNeutralSelectionProvider);
  if (neutral != null) return neutral;
  final layout = ref.watch(wheelLayoutProvider).value;
  if (layout == null) return null;
  return layout.selectedSlot(ref.watch(wheelRotationProvider));
});

/// True while the wheel is being dragged or animated.
final wheelMovingProvider = NotifierProvider<WheelMovingNotifier, bool>(
  WheelMovingNotifier.new,
);

class WheelMovingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool moving) => state = moving;
}

/// The harmony chosen on the chip row; null means None (the default).
final wheelHarmonyTypeProvider =
    NotifierProvider<WheelHarmonyTypeNotifier, HarmonyType?>(
      WheelHarmonyTypeNotifier.new,
    );

class WheelHarmonyTypeNotifier extends Notifier<HarmonyType?> {
  @override
  HarmonyType? build() => null;

  void set(HarmonyType? type) => state = type;
}

/// The analogous spread in degrees (15–45, default 30), set by the slider
/// under the harmony chips. Kept in memory for the session.
final wheelAnalogousSpreadProvider =
    NotifierProvider<WheelAnalogousSpreadNotifier, double>(
      WheelAnalogousSpreadNotifier.new,
    );

class WheelAnalogousSpreadNotifier extends Notifier<double> {
  @override
  double build() => defaultAnalogousSpread;

  void set(double degrees) => state = degrees.clamp(15, 45).toDouble();
}

/// The number of monochromatic steps (3–5, default 3).
final wheelMonoStepsProvider = NotifierProvider<WheelMonoStepsNotifier, int>(
  WheelMonoStepsNotifier.new,
);

class WheelMonoStepsNotifier extends Notifier<int> {
  @override
  int build() => defaultMonoSteps;

  void set(int steps) => state = steps.clamp(3, 5);
}

/// The harmony base: the selection, held still while the wheel moves so the
/// overlay never changes mid-spin.
final wheelHarmonyBaseProvider = Provider<WheelSlot?>((ref) {
  final memo = ref.read(_harmonyBaseMemoProvider);
  final selection = ref.watch(wheelSelectionProvider);
  final layout = ref.watch(wheelLayoutProvider).value;
  if (ref.watch(wheelMovingProvider) && identical(memo.layout, layout)) {
    return memo.slot;
  }
  memo.layout = layout;
  return memo.slot = selection;
});

class _HarmonyBaseMemo {
  WheelLayout? layout;
  WheelSlot? slot;
}

final _harmonyBaseMemoProvider = Provider<_HarmonyBaseMemo>(
  (ref) => _HarmonyBaseMemo(),
);

/// The chosen harmony of the base, snapped to owned pencils on the stored
/// wheel model; null for None or when there is no base.
final wheelHarmonyProvider = Provider<HarmonyResult?>((ref) {
  final type = ref.watch(wheelHarmonyTypeProvider);
  if (type == null) return null;
  final base = ref.watch(wheelHarmonyBaseProvider);
  if (base == null) return null;
  final palette = ref.watch(activePaletteProvider).value;
  if (palette == null || palette.isEmpty) return null;
  final model =
      ref.watch(wheelModelProvider).value ??
      SettingsRepository.defaultWheelModel;
  return harmony(
    base.item.okLab.toOkLch(),
    type,
    Matcher(palette),
    model: model,
    analogousSpread: ref.watch(wheelAnalogousSpreadProvider),
    monoSteps: ref.watch(wheelMonoStepsProvider),
  );
});

/// The Picks tray: pencils long-pressed on the wheel, in pick order. Kept
/// in memory only, and emptied when the active system changes (its codes
/// belong to the old system).
final wheelPicksProvider =
    NotifierProvider<WheelPicksNotifier, List<ColorItem>>(
      WheelPicksNotifier.new,
    );

class WheelPicksNotifier extends Notifier<List<ColorItem>> {
  @override
  List<ColorItem> build() {
    ref.watch(activeSystemIdProvider.select((v) => v.value));
    return const [];
  }

  /// Adds [item] at the end; returns false (and changes nothing) when a
  /// pencil with its code is already in the tray.
  bool add(ColorItem item) {
    if (state.any((i) => i.code == item.code)) return false;
    state = List.unmodifiable([...state, item]);
    return true;
  }

  void remove(String code) => state = List.unmodifiable([
    for (final i in state)
      if (i.code != code) i,
  ]);

  void clear() => state = const [];
}
