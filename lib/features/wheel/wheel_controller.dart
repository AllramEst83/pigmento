import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/harmony/harmony_engine.dart' show WheelModel;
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

/// How far the wheel is turned, in degrees clockwise. Story 7 animates this.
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

  void set(double degrees) {
    ref.read(_rotationMemoProvider).rotation = degrees;
    state = degrees;
  }
}

class _RotationMemo {
  WheelLayout? layout;
  double rotation = 0;
}

final _rotationMemoProvider = Provider<_RotationMemo>((ref) => _RotationMemo());

/// The outer slot under the pointer, or null when the ring is empty.
final wheelSelectionProvider = Provider<WheelSlot?>((ref) {
  final layout = ref.watch(wheelLayoutProvider).value;
  if (layout == null) return null;
  return layout.selectedSlot(ref.watch(wheelRotationProvider));
});
