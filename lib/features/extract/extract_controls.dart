import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/extraction/extraction_constants.dart';
import '../../core/extraction/extractor.dart';
import '../../core/value/value_study.dart';
import 'extract_controller.dart';
import 'photo_source.dart';

/// Snackbar text when more colours would be locked than the count allows.
const String overLimitMessage = 'Unlock or remove a colour first';

/// Snackbar text when a picked photo cannot be decoded.
const String unreadableMessage = "Couldn't read that photo";

/// Snackbar text when extracting colours fails.
const String extractFailedMessage = "Couldn't extract the colours";

String modeLabel(ExtractionMode mode) => switch (mode) {
  ExtractionMode.dominant => 'Dominant',
  ExtractionMode.distinct => 'Distinct',
};

String moodLabel(Mood mood) => switch (mood) {
  Mood.original => 'Original',
  Mood.pastel => 'Pastel',
  Mood.muted => 'Muted',
  Mood.vivid => 'Vivid',
  Mood.dark => 'Dark',
};

String sortLabel(ExtractSort sort) => switch (sort) {
  ExtractSort.prominence => 'Prominence',
  ExtractSort.lightness => 'Lightness',
  ExtractSort.hue => 'Hue',
  ExtractSort.penNumber => 'Pen number',
};

void showExtractSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Title of the state shown when Android denies the camera or photos.
String accessDeniedTitle(PhotoOrigin origin) => switch (origin) {
  PhotoOrigin.camera => "Pigmento can't use the camera",
  PhotoOrigin.gallery => "Pigmento can't open your photos",
};

/// Body of the access-denied state.
const String accessDeniedBody =
    'Allow access in Android settings, or choose from the gallery.';

/// The origin whose permission was denied on the last pick, shown as a
/// state on the empty Extract screen; null otherwise.
final photoAccessDeniedProvider =
    NotifierProvider<PhotoAccessDeniedNotifier, PhotoOrigin?>(
      PhotoAccessDeniedNotifier.new,
    );

class PhotoAccessDeniedNotifier extends Notifier<PhotoOrigin?> {
  @override
  PhotoOrigin? build() => null;

  void set(PhotoOrigin? origin) => state = origin;
}

/// Picks a photo from [origin] and reports an unreadable one or a denied
/// permission.
Future<void> pickPhoto(
  BuildContext context,
  WidgetRef ref,
  PhotoOrigin origin,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final denied = ref.read(photoAccessDeniedProvider.notifier);
  final hadPhoto = ref.read(extractControllerProvider).photo != null;
  final outcome = await ref
      .read(extractControllerProvider.notifier)
      .pick(origin);
  switch (outcome) {
    case PickOutcome.unreadable:
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(unreadableMessage)));
    case PickOutcome.denied:
      if (hadPhoto) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(accessDeniedTitle(origin)),
              action: const SnackBarAction(
                label: 'Open settings',
                onPressed: openAppSettings,
              ),
            ),
          );
      } else {
        denied.set(origin);
      }
    case PickOutcome.picked:
      denied.set(null);
    case PickOutcome.cancelled:
      break;
  }
}

/// Camera and Gallery buttons.
class PhotoButtons extends ConsumerWidget {
  const PhotoButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Disabled while busy, so picks never overlap.
    final busy = ref.watch(extractControllerProvider.select((s) => s.busy));
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: busy
              ? null
              : () => pickPhoto(context, ref, PhotoOrigin.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Camera'),
        ),
        FilledButton.tonalIcon(
          onPressed: busy
              ? null
              : () => pickPhoto(context, ref, PhotoOrigin.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Gallery'),
        ),
      ],
    );
  }
}

/// Every extraction control. One widget: a bottom sheet on compact widths,
/// a permanent side panel on wider ones.
class ExtractControls extends ConsumerWidget {
  const ExtractControls({
    super.key,
    this.inSheet = false,
    this.scrollController,
    this.header,
    this.onArmNeutralSpot,
  });

  /// Shown in the compact sheet.
  final bool inSheet;

  /// Shown above the controls (the compact sheet's peek header).
  final Widget? header;

  /// Called when the neutral spot is armed in the sheet, so the sheet can
  /// get out of the photo's way.
  final VoidCallback? onArmNeutralSpot;

  /// The sheet's scroll controller, so dragging the content also drags the
  /// sheet (and closes it once dragged down from the top).
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(extractControllerProvider);
    final settings = state.settings;
    final controller = ref.read(extractControllerProvider.notifier);

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: theme.textTheme.labelSmall!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    return ListView(
      key: const ValueKey('extract-controls'),
      controller: scrollController,
      shrinkWrap: scrollController == null,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        ?header,
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: PhotoButtons(),
        ),
        _CountSlider(count: settings.count),
        heading('Mode'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ExtractionMode>(
            segments: [
              for (final m in ExtractionMode.values)
                ButtonSegment(value: m, label: Text(modeLabel(m))),
            ],
            selected: {settings.mode},
            onSelectionChanged: (s) => controller.setMode(s.single),
          ),
        ),
        heading('Mood'),
        _Chips<Mood>(
          values: Mood.values,
          selected: settings.mood,
          label: moodLabel,
          onSelected: controller.setMood,
        ),
        heading('Sort'),
        _Chips<ExtractSort>(
          values: ExtractSort.values,
          selected: settings.sort,
          label: sortLabel,
          onSelected: controller.setSort,
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: const Text('Value check'),
          subtitle: const Text('Greyscale with L* on each pencil'),
          value: settings.valueCheck,
          onChanged: controller.setValueCheck,
        ),
        if (state.photo != null) ...[
          SwitchListTile(
            key: const ValueKey('value-study-switch'),
            title: const Text('Value study'),
            subtitle: const Text('Photo in value bands, each with a pencil'),
            value: settings.valueStudy,
            onChanged: controller.setValueStudy,
          ),
          if (settings.valueStudy)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SegmentedButton<int>(
                key: const ValueKey('value-bands'),
                segments: [
                  for (var n = minValueBands; n <= maxValueBands; n++)
                    ButtonSegment(
                      value: n,
                      label: Text('$n'),
                      tooltip: '$n bands',
                    ),
                ],
                selected: {settings.valueBands},
                onSelectionChanged: (s) => controller.setValueBands(s.single),
              ),
            ),
        ],
        SwitchListTile(
          title: const Text('Neutral spot'),
          subtitle: Text(
            state.pickingWhiteBalance
                ? 'Tap a grey or white spot in the photo'
                : settings.whiteBalance != null
                ? 'White balance set'
                : 'White balance from a tapped spot',
          ),
          value: state.pickingWhiteBalance,
          onChanged: state.photo == null
              ? null
              : (on) {
                  controller.setPickingWhiteBalance(on);
                  if (on && inSheet) onArmNeutralSpot?.call();
                },
        ),
        if (settings.whiteBalance != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                onPressed: controller.clearWhiteBalance,
                child: const Text('Reset white balance'),
              ),
            ),
          ),
      ],
    );
  }
}

/// The colour count. Dragging only moves the label; the count is applied
/// (re-extracted and saved) when the drag ends.
class _CountSlider extends ConsumerStatefulWidget {
  const _CountSlider({required this.count});

  final int count;

  @override
  ConsumerState<_CountSlider> createState() => _CountSliderState();
}

class _CountSliderState extends ConsumerState<_CountSlider> {
  int? _dragging;

  @override
  Widget build(BuildContext context) {
    final value = _dragging ?? widget.count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            'Colours: $value',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        Slider(
          key: const ValueKey('count-slider'),
          value: value.toDouble(),
          min: minColorCount.toDouble(),
          max: maxColorCount.toDouble(),
          divisions: maxColorCount - minColorCount,
          label: '$value',
          semanticFormatterCallback: (v) => '${v.round()} colours',
          onChanged: (v) => setState(() => _dragging = v.round()),
          onChangeEnd: (v) {
            setState(() => _dragging = null);
            final ok = ref
                .read(extractControllerProvider.notifier)
                .setCount(v.round());
            if (!ok) showExtractSnackBar(context, overLimitMessage);
          },
        ),
      ],
    );
  }
}

class _Chips<T> extends StatelessWidget {
  const _Chips({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final void Function(T) onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final v in values)
            ChoiceChip(
              label: Text(label(v)),
              selected: v == selected,
              onSelected: (_) => onSelected(v),
            ),
        ],
      ),
    );
  }
}
