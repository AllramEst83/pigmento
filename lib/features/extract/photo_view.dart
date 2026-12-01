import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/cielab.dart';
import '../../core/color/oklab.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import '../../core/extraction/normalize.dart';
import 'extract_controller.dart';
import 'photo_loupe.dart';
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
/// Pressing and holding shows a magnifier with a crosshair that follows the
/// finger; releasing over the photo picks the spot under the crosshair
/// (releasing off the photo cancels).
class PhotoView extends ConsumerStatefulWidget {
  const PhotoView({super.key, required this.onTapOutcome});

  /// Called with what a tap on the photo did (for snackbars).
  final void Function(TapOutcome outcome) onTapOutcome;

  @override
  ConsumerState<PhotoView> createState() => _PhotoViewState();
}

class _PhotoViewState extends ConsumerState<PhotoView> {
  final _loupe = OverlayPortalController();

  /// The finger while holding, in the photo's local coordinates.
  Offset? _hold;

  /// Full-resolution pixels of [_pixelsOf], read on the first hold.
  RgbaPixels? _pixels;
  ui.Image? _pixelsOf;

  void _loadPixels(ui.Image image) {
    if (identical(image, _pixelsOf)) return;
    _pixelsOf = image;
    _pixels = null;
    readPixels(image).then((pixels) {
      if (mounted && identical(_pixelsOf, image)) _pixels = pixels;
    }, onError: (Object _) {});
  }

  void _holdAt(Offset local, ui.Image image) {
    _loadPixels(image);
    setState(() => _hold = local);
    if (!_loupe.isShowing) _loupe.show();
  }

  void _endHold() {
    if (_loupe.isShowing) _loupe.hide();
    if (_hold != null) setState(() => _hold = null);
  }

  @override
  Widget build(BuildContext context) {
    final onTapOutcome = widget.onTapOutcome;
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
        // The study hides the markers, so the photo only picks the
        // white-balance spot then.
        final picks = !study || state.pickingWhiteBalance;
        return OverlayPortal(
          overlayLocation: OverlayChildLocation.rootOverlay,
          controller: _loupe,
          overlayChildBuilder: (overlayContext) => _buildLoupe(
            overlayContext,
            image: image,
            fitted: fitted,
            valueCheck: valueCheck && !study,
            pickingWhiteBalance: state.pickingWhiteBalance,
          ),
          child: Center(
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
                  onLongPressStart: picks
                      ? (d) => _holdAt(d.localPosition, image)
                      : null,
                  onLongPressMoveUpdate: picks
                      ? (d) => _holdAt(d.localPosition, image)
                      : null,
                  onLongPressCancel: _endHold,
                  onLongPressEnd: picks
                      ? (d) {
                          final at = d.localPosition;
                          _endHold();
                          // Released off the photo: cancelled.
                          if (!(Offset.zero & fitted).contains(at)) return;
                          onTapOutcome(
                            ref
                                .read(extractControllerProvider.notifier)
                                .tapPhoto(
                                  at.dx / fitted.width,
                                  at.dy / fitted.height,
                                  fine: _pixels,
                                ),
                          );
                        }
                      : null,
                  onTapUp: !picks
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
                        // Centred on the sample, but kept inside the photo
                        // so edge samples are not clipped.
                        Positioned(
                          left: (m.x * fitted.width - markerSize / 2).clamp(
                            0.0,
                            math.max(0.0, fitted.width - markerSize),
                          ),
                          top: (m.y * fitted.height - markerSize / 2).clamp(
                            0.0,
                            math.max(0.0, fitted.height - markerSize),
                          ),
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
                                        .read(
                                          extractControllerProvider.notifier,
                                        )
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
          ),
        );
      },
    );
  }

  /// The magnifier, placed in the root overlay clear of the finger.
  Widget _buildLoupe(
    BuildContext overlayContext, {
    required ui.Image image,
    required Size fitted,
    required bool valueCheck,
    required bool pickingWhiteBalance,
  }) {
    final hold = _hold;
    final box = context.findRenderObject();
    if (hold == null || box is! RenderBox || !box.attached) {
      return const SizedBox.shrink();
    }
    // The photo sits centred in this widget's box.
    final origin = Offset(
      (box.size.width - fitted.width) / 2,
      (box.size.height - fitted.height) / 2,
    );
    final finger = box.localToGlobal(origin + hold);
    final media = MediaQuery.of(overlayContext);
    final bounds = media.padding.deflateRect(Offset.zero & media.size);
    final center = loupeCenterFor(finger, bounds);

    final x = (hold.dx / fitted.width).clamp(0.0, 1.0);
    final y = (hold.dy / fitted.height).clamp(0.0, 1.0);
    final onScreen = fitted.width / image.width;
    final pixelSize = math.max(
      onScreen * loupeMagnification,
      loupeMinPixelSize,
    );
    Color? ring;
    if (!pickingWhiteBalance) {
      final color = ref
          .read(extractControllerProvider.notifier)
          .colorAt(x, y, fine: _pixels);
      if (color != null) {
        ring = valueCheck ? greyColorOf(color) : colorOfOkLab(color);
      }
    }
    return Positioned(
      left: center.dx - loupeSize / 2,
      top: center.dy - loupeSize / 2,
      child: PhotoLoupe(
        image: image,
        center: Offset(x * image.width, y * image.height),
        pixelSize: pixelSize,
        ringColor: ring,
        greyscale: valueCheck ? greyscaleFilter : null,
      ),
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
