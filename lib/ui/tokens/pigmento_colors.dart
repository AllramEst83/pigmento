import 'package:material_ui/material_ui.dart';

import 'pigmento_tokens.dart';

/// Colour roles Material's ColorScheme does not cover.
class PigmentoColors extends ThemeExtension<PigmentoColors> {
  const PigmentoColors({
    required this.swatchWell,
    required this.swatchDivider,
    required this.paper,
    required this.onPaper,
    required this.onPaperVariant,
    required this.gradeGreat,
    required this.gradeClose,
    required this.gradeFar,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.wheelGrid,
    required this.wheelTick,
    required this.wheelPointer,
    required this.overlayStroke,
    required this.overlayFill,
    required this.focusRing,
    required this.shimmerHighlight,
  });

  final Color swatchWell;
  final Color swatchDivider;
  final Color paper;
  final Color onPaper;
  final Color onPaperVariant;
  final Color gradeGreat;
  final Color gradeClose;
  final Color gradeFar;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color wheelGrid;
  final Color wheelTick;
  final Color wheelPointer;
  final Color overlayStroke;
  final Color overlayFill;
  final Color focusRing;
  final Color shimmerHighlight;

  factory PigmentoColors.from(PigmentoTokens t) => PigmentoColors(
    swatchWell: t.swatchWell,
    swatchDivider: t.swatchDivider,
    paper: t.paper,
    onPaper: t.onPaper,
    onPaperVariant: t.onPaperVariant,
    gradeGreat: t.gradeGreat,
    gradeClose: t.gradeClose,
    gradeFar: t.gradeFar,
    warningContainer: t.warningContainer,
    onWarningContainer: t.onWarningContainer,
    wheelGrid: t.wheelGrid,
    wheelTick: t.wheelTick,
    wheelPointer: t.wheelPointer,
    overlayStroke: t.overlayStroke,
    overlayFill: t.overlayFill,
    focusRing: t.focusRing,
    shimmerHighlight: t.shimmerHighlight,
  );

  @override
  PigmentoColors copyWith() => this;

  @override
  PigmentoColors lerp(PigmentoColors? other, double t) {
    if (other == null) return this;
    return PigmentoColors(
      swatchWell: Color.lerp(swatchWell, other.swatchWell, t)!,
      swatchDivider: Color.lerp(swatchDivider, other.swatchDivider, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      onPaper: Color.lerp(onPaper, other.onPaper, t)!,
      onPaperVariant: Color.lerp(onPaperVariant, other.onPaperVariant, t)!,
      gradeGreat: Color.lerp(gradeGreat, other.gradeGreat, t)!,
      gradeClose: Color.lerp(gradeClose, other.gradeClose, t)!,
      gradeFar: Color.lerp(gradeFar, other.gradeFar, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      wheelGrid: Color.lerp(wheelGrid, other.wheelGrid, t)!,
      wheelTick: Color.lerp(wheelTick, other.wheelTick, t)!,
      wheelPointer: Color.lerp(wheelPointer, other.wheelPointer, t)!,
      overlayStroke: Color.lerp(overlayStroke, other.overlayStroke, t)!,
      overlayFill: Color.lerp(overlayFill, other.overlayFill, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      shimmerHighlight: Color.lerp(
        shimmerHighlight,
        other.shimmerHighlight,
        t,
      )!,
    );
  }
}
