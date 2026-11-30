import '../color/color_item_color.dart';
import '../color/oklab.dart';
import '../color/ryb.dart';
import '../harmony/harmony_engine.dart';
import '../model/color_system.dart';
import 'hue_family.dart';

/// How the outer ring is ordered and tinted.
enum WheelGrouping {
  /// Hue order on the wheel model, tinted by hue family.
  hueFamily,

  /// Warm half then cool half, each in hue order.
  warmCool,

  /// Hue order; the chosen box's pencils at full strength, the rest dimmed.
  byBox,

  /// The palette's (pen-number) order.
  penOrder,

  /// Owned pencils first, then missing ones; each in hue order.
  ownedMissing,
}

/// What the distance of an outer dot from the centre shows.
enum RingMode {
  /// OKLCH chroma, normalised to the most chromatic pencil on the ring.
  hue,

  /// OKLCH lightness.
  value,
}

/// Inner edge of the outer ring, as a fraction of the wheel radius.
const double outerRingMin = 0.55;

/// Outer edge of the outer ring, as a fraction of the wheel radius.
const double outerRingMax = 1.0;

/// Radius of the neutral disc's ring of dots, as a fraction of the wheel
/// radius. The selection centre sits inside it.
const double neutralRingRadius = 0.43;

/// One pencil placed on the wheel.
class WheelSlot {
  const WheelSlot({
    required this.item,
    required this.family,
    required this.angle,
    required this.radius,
    this.dimmed = false,
    this.missing = false,
  });

  final ColorItem item;
  final HueFamily family;

  /// Degrees clockwise from 12 o'clock, before rotation.
  final double angle;

  /// Distance from the centre as a fraction of the wheel radius (0..1).
  final double radius;

  /// Drawn faded (outside the chosen box, or missing).
  final bool dimmed;

  /// Not owned (only present when show-all is on).
  final bool missing;
}

/// A tinted arc of the outer ring covering consecutive slots.
class WheelSector {
  const WheelSector({
    required this.startAngle,
    required this.sweep,
    this.family,
    this.temperature,
  });

  /// Degrees clockwise from 12 o'clock, before rotation.
  final double startAngle;
  final double sweep;
  final HueFamily? family;
  final Temperature? temperature;
}

/// The palette laid out as wheel slots. Pure geometry: building is the only
/// expensive step, and selection maths never rebuilds anything.
class WheelLayout {
  WheelLayout._(this.outer, this.neutrals, this.sectors);

  /// Chromatic pencils, evenly spaced; slot `i` is at `i * 360 / n`.
  final List<WheelSlot> outer;

  /// Greys and browns in lightness order, dark first, in the inner disc.
  final List<WheelSlot> neutrals;

  /// Tinted arcs for the hue-family and warm/cool groupings.
  final List<WheelSector> sectors;

  static final WheelLayout empty = WheelLayout._(const [], const [], const []);

  /// Lays out [palette] (owned, in palette order) plus [missing] items, which
  /// are dimmed and flagged missing.
  ///
  /// [boxCodes] are the chosen box's codes for [WheelGrouping.byBox].
  /// [systemOrder] gives the pen order when [missing] is not empty; without
  /// it pen order is [palette] then [missing].
  static WheelLayout build({
    required List<ColorItem> palette,
    List<ColorItem> missing = const [],
    WheelGrouping grouping = WheelGrouping.hueFamily,
    RingMode ringMode = RingMode.hue,
    WheelModel model = WheelModel.ryb,
    Set<String>? boxCodes,
    List<String>? systemOrder,
  }) {
    final entries = <_Entry>[
      for (final (i, item) in palette.indexed) _Entry(item, i, false, model),
      for (final (i, item) in missing.indexed)
        _Entry(item, palette.length + i, true, model),
    ];
    if (systemOrder != null) {
      final rank = {for (final (i, c) in systemOrder.indexed) c: i};
      for (final e in entries) {
        e.order = rank[e.item.code] ?? systemOrder.length + e.order;
      }
    }

    final chromatic = [
      for (final e in entries)
        if (!e.family.isNeutral) e,
    ];
    final neutral = [
      for (final e in entries)
        if (e.family.isNeutral) e,
    ];

    int byHue(_Entry a, _Entry b) {
      final c = a.hue.compareTo(b.hue);
      return c != 0 ? c : a.order.compareTo(b.order);
    }

    final List<_Entry> ordered;
    switch (grouping) {
      case WheelGrouping.hueFamily || WheelGrouping.byBox:
        ordered = [...chromatic]..sort(byHue);
      case WheelGrouping.penOrder:
        ordered = [...chromatic]..sort((a, b) => a.order.compareTo(b.order));
      case WheelGrouping.ownedMissing:
        ordered = [
          ...[...chromatic.where((e) => !e.missing)]..sort(byHue),
          ...[...chromatic.where((e) => e.missing)]..sort(byHue),
        ];
      case WheelGrouping.warmCool:
        // Start the warm half at the red band so reds stay together.
        final redStart = switch (model) {
          WheelModel.ryb => redRybStart,
          WheelModel.oklch => rybToOkHue(redRybStart),
        };
        double fromRed(_Entry e) => normalizeHue(e.hue - redStart);
        ordered = [
          ...[
            ...chromatic.where((e) => e.family.temperature == Temperature.warm),
          ]..sort((a, b) {
            final c = fromRed(a).compareTo(fromRed(b));
            return c != 0 ? c : a.order.compareTo(b.order);
          }),
          ...[
            ...chromatic.where((e) => e.family.temperature == Temperature.cool),
          ]..sort(byHue),
        ];
    }

    bool dim(_Entry e) =>
        e.missing ||
        (grouping == WheelGrouping.byBox &&
            boxCodes != null &&
            !boxCodes.contains(e.item.code));

    var maxChroma = 0.0;
    for (final e in ordered) {
      if (e.lch.c > maxChroma) maxChroma = e.lch.c;
    }
    double ringRadius(_Entry e) {
      final t = switch (ringMode) {
        RingMode.hue => maxChroma > 0 ? e.lch.c / maxChroma : 1.0,
        RingMode.value => e.lch.l,
      };
      return outerRingMin + (outerRingMax - outerRingMin) * t.clamp(0.0, 1.0);
    }

    final n = ordered.length;
    final step = n == 0 ? 0.0 : 360 / n;
    final outer = [
      for (final (i, e) in ordered.indexed)
        WheelSlot(
          item: e.item,
          family: e.family,
          angle: i * step,
          radius: ringRadius(e),
          dimmed: dim(e),
          missing: e.missing,
        ),
    ];

    neutral.sort((a, b) {
      final c = a.lch.l.compareTo(b.lch.l);
      return c != 0 ? c : a.order.compareTo(b.order);
    });
    final m = neutral.length;
    final neutrals = [
      for (final (i, e) in neutral.indexed)
        WheelSlot(
          item: e.item,
          family: e.family,
          angle: i * 360 / m,
          radius: neutralRingRadius,
          dimmed: dim(e),
          missing: e.missing,
        ),
    ];

    return WheelLayout._(
      List.unmodifiable(outer),
      List.unmodifiable(neutrals),
      List.unmodifiable(_sectors(outer, grouping, step)),
    );
  }

  static List<WheelSector> _sectors(
    List<WheelSlot> outer,
    WheelGrouping grouping,
    double step,
  ) {
    Object? keyOf(WheelSlot s) => switch (grouping) {
      WheelGrouping.hueFamily => s.family,
      WheelGrouping.warmCool => s.family.temperature,
      _ => null,
    };
    if (outer.isEmpty || keyOf(outer.first) == null) return const [];

    final sectors = <WheelSector>[];
    var start = 0;
    for (var i = 1; i <= outer.length; i++) {
      if (i < outer.length && keyOf(outer[i]) == keyOf(outer[start])) continue;
      final first = outer[start];
      sectors.add(
        WheelSector(
          startAngle: first.angle - step / 2,
          sweep: (i - start) * step,
          family: grouping == WheelGrouping.hueFamily ? first.family : null,
          temperature: grouping == WheelGrouping.warmCool
              ? first.family.temperature
              : null,
        ),
      );
      start = i;
    }
    return sectors;
  }

  /// Angular spacing of the outer slots, in degrees (0 when empty).
  double get step => outer.isEmpty ? 0 : 360 / outer.length;

  /// The outer slot nearest the 12 o'clock pointer when the wheel is turned
  /// clockwise by [rotation] degrees, or null when the ring is empty. Ties go
  /// to the lower slot index.
  int? selectedIndex(double rotation) {
    if (outer.isEmpty) return null;
    var best = 0;
    var bestDistance = double.infinity;
    for (final (i, slot) in outer.indexed) {
      final a = normalizeHue(slot.angle + rotation);
      final d = a > 180 ? 360 - a : a;
      if (d < bestDistance - 1e-9) {
        best = i;
        bestDistance = d;
      }
    }
    return best;
  }

  /// The selected outer slot at [rotation], or null.
  WheelSlot? selectedSlot(double rotation) => switch (selectedIndex(rotation)) {
    final i? => outer[i],
    null => null,
  };

  /// The rotation that brings outer slot [index] under the pointer.
  double rotationFor(int index) => -outer[index].angle;

  /// The index of the outer slot showing [code], or null.
  int? indexOfCode(String code) {
    for (final (i, slot) in outer.indexed) {
      if (slot.item.code == code) return i;
    }
    return null;
  }
}

class _Entry {
  _Entry(this.item, this.order, this.missing, WheelModel model)
    : lch = item.okLab.toOkLch(),
      family = classify(item, model),
      hue = wheelHue(item, model);

  final ColorItem item;
  int order;
  final bool missing;
  final OkLch lch;
  final HueFamily family;
  final double hue;
}
