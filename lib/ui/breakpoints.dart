/// Material 3 window size classes, decided purely by available width.
///
/// Never derive these from device type or orientation: a tablet in
/// split-screen can be compact and an unfolded foldable can be expanded.
library;

/// Smallest width (dp) of the medium window class.
const double kMediumMinWidth = 600;

/// Smallest width (dp) of the expanded window class.
const double kExpandedMinWidth = 840;

enum WindowClass { compact, medium, expanded }

/// Maps an available width in dp to its [WindowClass].
///
/// Compact < 600, Medium 600–839, Expanded ≥ 840.
WindowClass windowClassForWidth(double width) {
  if (width >= kExpandedMinWidth) return WindowClass.expanded;
  if (width >= kMediumMinWidth) return WindowClass.medium;
  return WindowClass.compact;
}
