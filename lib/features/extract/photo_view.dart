import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/cielab.dart';
import '../../core/color/oklab.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import 'extract_controller.dart';
import 'value_study_view.dart';

/// Screen colour of an OKLab colour (clamped to sRGB).
Color colorOfOkLab(OkLab c) => colorFromHex(c.toHex());

/// Grey of the same CIELAB L* as [c], for the value check.
Color greyColorOf(OkLab c) => colorFromHex(Lab(c.toLab().l, 0, 0).toHex());

/// Black or white, whichever reads better on a colour of OKLab lightness [l].
Color inkOn(double l) => l > 0.65 ? Colors.black : Colors.white;

/// Greyscale (Rec. 709 luma) colour filter for the value check.
const ColorFilter greyscaleFilter = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
]);

/// Shown over the photo while the neutral spot is armed.
const String neutralSpotPrompt = 'Tap a neutral grey or white spot';

/// Size of a numbered marker on the photo.
const double markerSize = 28;

/// The photo with a numbered marker where each colour sits. Tapping adds
/// that spot as a colour, or picks the white-balance spot when armed.
class PhotoView extends ConsumerWidget {
  const PhotoView({super.key, required this.onTapOutcome});

  /// Called with what a tap on the photo did (for snackbars).
  final void Function(TapOutcome outcome) onTapOutcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(extractControllerProvider);
    final photo = state.photo;
    if (photo == null) {
      return const Shimmer(child: SizedBox.expand());
    }
    // While the value study shows, the photo is posterised and the markers
    // are hidden.
    final bands = ref.watch(valueBandsProvider);
    final study = bands != null && bands.isNotEmpty;
    final markers = study
        ? const <ExtractMarker>[]
        : ref.watch(extractViewProvider).markers;
    final valueCheck = state.settings.valueCheck;
    final image = photo.display;
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());

    return LayoutBuilder(
      builder: (context, constraints) {
        final fitted = applyBoxFit(
          BoxFit.contain,
          imageSize,
          constraints.biggest,
        ).destination;
        Widget picture = study
            ? PosterizedPhoto(display: image, bands: bands)
            : RawImage(image: image, fit: BoxFit.fill);
        if (valueCheck && !study) {
          picture = ColorFiltered(colorFilter: greyscaleFilter, child: picture);
        }
        return Center(
          child: SizedBox.fromSize(
            key: const ValueKey('extract-photo'),
            size: fitted,
            child: Semantics(
              label: state.pickingWhiteBalance
                  ? 'Photo. Tap a neutral grey or white spot'
                  : study
                  ? 'Photo in ${bands.length} value bands'
                  : 'Photo. Tap to add a colour',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // The study hides the markers, so taps only pick the
                // white-balance spot then.
                onTapUp: study && !state.pickingWhiteBalance
                    ? null
                    : (d) => onTapOutcome(
                        ref
                            .read(extractControllerProvider.notifier)
                            .tapPhoto(
                              d.localPosition.dx / fitted.width,
                              d.localPosition.dy / fitted.height,
                            ),
                      ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: picture),
                    for (final m in markers)
                      Positioned(
                        left: m.x * fitted.width - markerSize / 2,
                        top: m.y * fitted.height - markerSize / 2,
                        child: _Marker(marker: m, valueCheck: valueCheck),
                      ),
                    if (state.pickingWhiteBalance)
                      Positioned(
                        left: 8,
                        right: 8,
                        top: 8,
                        child: Material(
                          key: const ValueKey('neutral-spot-banner'),
                          color: Theme.of(context).colorScheme.inverseSurface
                              .withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    neutralSpotPrompt,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onInverseSurface,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => ref
                                      .read(extractControllerProvider.notifier)
                                      .setPickingWhiteBalance(false),
                                  child: const Text('Cancel'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (state.busy)
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: Shimmer(child: SizedBox.expand()),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({required this.marker, required this.valueCheck});

  final ExtractMarker marker;
  final bool valueCheck;

  @override
  Widget build(BuildContext context) {
    final c = marker.color;
    final fill = valueCheck ? greyColorOf(c) : colorOfOkLab(c);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('marker-${marker.number}'),
          width: markerSize,
          height: markerSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black54)],
          ),
          child: Text(
            '${marker.number}',
            style: TextStyle(
              color: inkOn(c.l),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// A light band sweeping over its area: the progress shimmer.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: 'Working',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value * 3 - 1;
          return DecoratedBox(
            key: const ValueKey('shimmer'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(t - 1, -0.3),
                end: Alignment(t + 1, 0.3),
                colors: [
                  base.withValues(alpha: 0.35),
                  Colors.white.withValues(alpha: 0.35),
                  base.withValues(alpha: 0.35),
                ],
              ),
            ),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
