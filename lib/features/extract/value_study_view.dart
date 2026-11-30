import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/value/value_study.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import 'extract_controller.dart';
import 'photo_view.dart' show greyscaleFilter;
import 'swatch_strip.dart' show swatchHeight, swatchWidth;

/// Pencil slot text of a band when no pencils are owned.
const String noPencilsOwnedText = 'No pencils owned';

/// Note on a band whose pencil another band also uses.
const String samePencilText = 'same pencil';

/// Smallest height of a band card.
const double bandCardMinHeight = 48;

/// "34 to 52" style L* range of [band].
String bandRangeText(ValueBand band) =>
    '${band.minL.round()} to ${band.maxL.round()}';

/// Share of [band] as a whole percentage.
String bandShareText(ValueBand band) => '${(band.share * 100).round()} %';

/// The semantics label of a band card, e.g. "Band 2 of 4, L* 34 to 52,
/// 28 %, pencil 049 Payne's grey".
String bandSemanticsLabel(ValueStudyBand b, int bandCount) {
  final p = b.pencil;
  final pencil = p == null
      ? noPencilsOwnedText
      : 'pencil ${p.code} ${p.name}${b.samePencil ? ', $samePencilText' : ''}';
  return 'Band ${b.band.index + 1} of $bandCount, '
      'L* ${bandRangeText(b.band)}, ${bandShareText(b.band)}, $pencil';
}

/// Screen colour of a band's grey.
Color bandGreyColor(ValueBand band) => colorFromHex(band.grey.toHex());

/// Arguments of [_posterize]; sent to an isolate.
class _PosterizeJob {
  const _PosterizeJob(this.rgba, this.width, this.height, this.bands);

  final Uint8List rgba;
  final int width;
  final int height;
  final List<ValueBand> bands;
}

Uint8List _posterize(_PosterizeJob job) =>
    posterizeRgba(job.rgba, job.width, job.height, job.bands);

/// [display] posterised into [bands]' greys. The pixels are read once per
/// photo and posterised off the UI thread; until the first result is ready
/// the photo shows in greyscale.
class PosterizedPhoto extends StatefulWidget {
  const PosterizedPhoto({
    super.key,
    required this.display,
    required this.bands,
  });

  final ui.Image display;
  final List<ValueBand> bands;

  @override
  State<PosterizedPhoto> createState() => _PosterizedPhotoState();
}

class _PosterizedPhotoState extends State<PosterizedPhoto> {
  ui.Image? _result;
  Uint8List? _rgba;
  int _job = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(PosterizedPhoto old) {
    super.didUpdateWidget(old);
    final newPhoto = !identical(old.display, widget.display);
    if (newPhoto) {
      // Never draw the last photo's study over the new one.
      _rgba = null;
      _result?.dispose();
      _result = null;
    }
    if (newPhoto || !identical(old.bands, widget.bands)) _run();
  }

  Future<void> _run() async {
    final job = ++_job;
    final display = widget.display;
    final bands = widget.bands;
    try {
      var rgba = _rgba;
      if (rgba == null) {
        final own = display.clone();
        try {
          final data = await own.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          );
          if (data == null) return;
          rgba = data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          own.dispose();
        }
        if (!mounted || job != _job) return;
        _rgba = rgba;
      }
      final width = display.width;
      final height = display.height;
      final pixels = await compute(
        _posterize,
        _PosterizeJob(rgba, width, height, bands),
      );
      if (!mounted || job != _job) return;
      final image = await _imageFromRgba(pixels, width, height);
      if (!mounted || job != _job) {
        image.dispose();
        return;
      }
      final old = _result;
      setState(() => _result = image);
      old?.dispose();
    } on Object {
      // Keep whatever is shown; the greyscale photo stands in.
    }
  }

  @override
  void dispose() {
    _job++;
    _result?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result == null) {
      return ColorFiltered(
        colorFilter: greyscaleFilter,
        child: RawImage(image: widget.display, fit: BoxFit.fill),
      );
    }
    return RawImage(
      key: const ValueKey('value-study-image'),
      image: result,
      fit: BoxFit.fill,
    );
  }
}

Future<ui.Image> _imageFromRgba(Uint8List rgba, int width, int height) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    codec = await descriptor.instantiateCodec();
    return (await codec.getNextFrame()).image;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

/// The value study's bands, dark to light, as a horizontal strip or a
/// vertical column (mirrors the swatch strip).
class ValueBandStrip extends ConsumerWidget {
  const ValueBandStrip({super.key, this.axis = Axis.horizontal});

  final Axis axis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(valueStudyProvider) ?? const <ValueStudyBand>[];
    if (study.isEmpty) {
      return const Center(child: Text('No values to study'));
    }
    return ListView.separated(
      key: const ValueKey('value-band-strip'),
      scrollDirection: axis,
      padding: const EdgeInsets.all(8),
      itemCount: study.length,
      separatorBuilder: (_, _) => const SizedBox.square(dimension: 8),
      itemBuilder: (context, i) => SizedBox(
        width: swatchWidth,
        height: swatchHeight,
        child: ValueBandCard(band: study[i], bandCount: study.length),
      ),
    );
  }
}

/// One band: its grey, the pencil's swatch, L* range, share and pencil.
class ValueBandCard extends StatelessWidget {
  const ValueBandCard({super.key, required this.band, required this.bandCount});

  final ValueStudyBand band;
  final int bandCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pencil = band.pencil;
    final b = band.band;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: bandCardMinHeight),
      child: Card(
        key: ValueKey('value-band-${b.index + 1}'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          container: true,
          label: bandSemanticsLabel(band, bandCount),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ColoredBox(
                  key: ValueKey('value-band-grey-${b.index + 1}'),
                  color: bandGreyColor(b),
                ),
              ),
              Expanded(
                child: ColoredBox(
                  color: pencil == null
                      ? scheme.surfaceContainerHighest
                      : colorFromHex(pencil.hex),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Band ${b.index + 1}',
                      style: theme.textTheme.labelMedium,
                    ),
                    Text(
                      'L* ${bandRangeText(b)} · ${bandShareText(b)}',
                      style: muted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (pencil == null)
                      Text(noPencilsOwnedText, style: muted, maxLines: 2)
                    else ...[
                      Text(
                        pencil.code,
                        style: theme.textTheme.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        pencil.name,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (band.samePencil) Text(samePencilText, style: muted),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
