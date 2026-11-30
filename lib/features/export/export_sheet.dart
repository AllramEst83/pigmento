import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/export/export_file_name.dart';
import '../../core/export/export_labels.dart';
import '../../core/export/swatch_csv.dart';
import '../../core/export/swatch_json.dart';
import '../../core/model/swatch.dart';
import '../../data/settings/settings_repository.dart';
import '../../data/swatches/swatch_repository.dart';
import '../pencils/collection_providers.dart';
import 'exporter.dart';
import 'swatch_card_painter.dart';

/// What the Export sheet writes.
enum ExportFormat {
  card('Card', 'png', 'image/png'),
  strip('Strip', 'png', 'image/png'),
  csv('CSV', 'csv', 'text/csv'),
  json('JSON', 'json', 'application/json');

  const ExportFormat(this.label, this.extension, this.mimeType);

  final String label;
  final String extension;
  final String mimeType;

  bool get isPng => this == card || this == strip;
}

const String exportFailedMessage = "Couldn't export";
const String savedToGalleryMessage = 'Saved to gallery';
const String galleryDeniedMessage = 'Allow photo access to save to the gallery';
const String galleryFailedMessage = "Couldn't save to the gallery";

/// User-facing name of an export label toggle.
String exportLabelText(ExportLabel label) => switch (label) {
  ExportLabel.number => 'Number',
  ExportLabel.name => 'Name',
  ExportLabel.hex => 'HEX',
  ExportLabel.rgb => 'RGB',
  ExportLabel.lightness => 'L*',
};

/// Decodes the swatch's own photo thumbnail, or null when it has none or it
/// cannot be read. The caller owns the image.
final exportPhotoLoaderProvider = Provider<Future<ui.Image?> Function(Swatch)>((
  ref,
) {
  final repo = ref.watch(swatchRepositoryProvider);
  return (swatch) async {
    try {
      final file = await repo.thumbnailFile(swatch);
      if (file == null || !await file.exists()) return null;
      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } on Object {
      return null;
    }
  };
});

/// Opens the Export sheet for [swatch].
Future<void> showExportSheet(BuildContext context, Swatch swatch) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.9,
        // Its own messenger, so snackbars show on the sheet, not behind it.
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: ExportSheet(swatch: swatch),
          ),
        ),
      ),
    );

/// The scaled-down card or strip: the export painter in a [FittedBox].
class SwatchCardPreview extends StatelessWidget {
  const SwatchCardPreview({super.key, required this.spec});

  final SwatchCardSpec spec;

  @override
  Widget build(BuildContext context) {
    final painter = SwatchCardPainter(spec);
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox.fromSize(
        size: painter.layout.size,
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

/// Format choice, label toggles, strip orientation, a live preview, Share
/// and (for PNGs) Save to gallery.
class ExportSheet extends ConsumerStatefulWidget {
  const ExportSheet({super.key, required this.swatch});

  final Swatch swatch;

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  ExportFormat _format = ExportFormat.card;
  bool _vertical = false;

  /// The labels after the user's toggles, ahead of the stored ones.
  Set<ExportLabel>? _labels;

  ui.Image? _photo;
  bool _photoLoaded = false;
  bool _busy = false;

  Swatch get swatch => widget.swatch;

  @override
  void initState() {
    super.initState();
    if (swatch.thumbnail == null) {
      _photoLoaded = true;
    } else {
      _loadPhoto();
    }
  }

  Future<void> _loadPhoto() async {
    final image = await ref.read(exportPhotoLoaderProvider)(swatch);
    if (!mounted) {
      image?.dispose();
      return;
    }
    setState(() {
      _photo = image;
      _photoLoaded = true;
    });
  }

  @override
  void dispose() {
    _photo?.dispose();
    super.dispose();
  }

  /// The stored labels and the footer, as of the last build.
  Set<ExportLabel> _storedLabels = defaultExportLabels;
  String _footer = '';

  Set<ExportLabel> get _currentLabels => _labels ?? _storedLabels;

  SwatchCardSpec _spec() => SwatchCardSpec(
    kind: switch (_format) {
      ExportFormat.card => CardLayoutKind.card,
      _ =>
        _vertical
            ? CardLayoutKind.stripVertical
            : CardLayoutKind.stripHorizontal,
    },
    entries: swatch.entries,
    labels: _currentLabels,
    photo: _format == ExportFormat.card ? _photo : null,
    footer: _format == ExportFormat.card ? _footer : '',
  );

  void _toggle(ExportLabel label, bool on) {
    final next = {..._currentLabels};
    on ? next.add(label) : next.remove(label);
    setState(() => _labels = next);
    ref.read(settingsRepositoryProvider).setExportLabels(next).catchError((
      Object _,
    ) {
      // The choice still applies to this export.
    });
  }

  String _text() => switch (_format) {
    ExportFormat.csv => exportSwatchCsv(swatch),
    ExportFormat.json => exportSwatchJson(swatch),
    _ => '',
  };

  Future<Uint8List> _bytes(SwatchCardSpec spec) async => _format.isPng
      ? await renderCardPng(spec)
      // UTF-8 without a BOM.
      : Uint8List.fromList(utf8.encode(_text()));

  /// Shows [text], unless the sheet (and its messenger) has gone.
  void _snack(ScaffoldMessengerState messenger, String text) {
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), persist: false));
  }

  Future<void> _share() async {
    final messenger = ScaffoldMessenger.of(context);
    final exporter = ref.read(exporterProvider);
    final tempDir = ref.read(exportTempDirectoryProvider);
    final spec = _spec();
    final format = _format;
    setState(() => _busy = true);
    Directory? folder;
    try {
      final bytes = await _bytes(spec);
      folder = await (await tempDir()).createTemp('pigmento_export_');
      final file = File(
        '${folder.path}/${exportFileName(swatch.name, format.extension)}',
      );
      await file.writeAsBytes(bytes, flush: true);
      await exporter.shareFile(file, mimeType: format.mimeType);
    } on Object {
      _snack(messenger, exportFailedMessage);
    } finally {
      try {
        await folder?.delete(recursive: true);
      } on Object {
        // The OS clears the temporary directory eventually.
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveToGallery() async {
    final messenger = ScaffoldMessenger.of(context);
    final exporter = ref.read(exporterProvider);
    final spec = _spec();
    final name = exportFileName(swatch.name, 'png');
    setState(() => _busy = true);
    try {
      final png = await renderCardPng(spec);
      await exporter.saveToGallery(
        png,
        name: name.substring(0, name.length - '.png'.length),
      );
      _snack(messenger, savedToGalleryMessage);
    } on GalleryPermissionDenied {
      _snack(messenger, galleryDeniedMessage);
    } on Object {
      _snack(messenger, galleryFailedMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final storedLabels = ref.watch(exportLabelsProvider);
    _storedLabels = storedLabels.value ?? defaultExportLabels;
    final labelsLoaded = storedLabels.hasValue;
    final systemValue = ref.watch(colorSystemProvider(swatch.systemId));
    final system = systemValue.value;
    final footerLoaded = systemValue.hasValue || systemValue.hasError;
    _footer = system == null
        ? '${swatch.systemId}, colours approximate'
        : cardFooterText(system.brand, system.name);
    final png = _format.isPng;
    final ready =
        !_busy &&
        (_format != ExportFormat.card || (_photoLoaded && footerLoaded));
    final labels = _currentLabels;

    return ListView(
      key: const ValueKey('export-sheet'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Text('Export “${swatch.name}”', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        SegmentedButton<ExportFormat>(
          key: const ValueKey('export-format'),
          showSelectedIcon: false,
          segments: [
            for (final f in ExportFormat.values)
              ButtonSegment(
                value: f,
                label: Text(f.label, key: ValueKey('export-format-${f.name}')),
              ),
          ],
          selected: {_format},
          onSelectionChanged: (s) => setState(() => _format = s.single),
        ),
        if (_format == ExportFormat.strip) ...[
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            key: const ValueKey('export-orientation'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.view_column_outlined),
                label: Text('Horizontal', key: ValueKey('export-horizontal')),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.view_stream_outlined),
                label: Text('Vertical', key: ValueKey('export-vertical')),
              ),
            ],
            selected: {_vertical},
            onSelectionChanged: (s) => setState(() => _vertical = s.single),
          ),
        ],
        if (png) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final l in ExportLabel.values)
                FilterChip(
                  key: ValueKey('export-label-${l.name}'),
                  label: Text(exportLabelText(l)),
                  selected: labels.contains(l),
                  // Until the stored labels arrive, a toggle would
                  // overwrite them with the defaults.
                  onSelected: labelsLoaded ? (on) => _toggle(l, on) : null,
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        _preview(theme),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            if (png)
              OutlinedButton.icon(
                key: const ValueKey('export-gallery'),
                onPressed: ready ? _saveToGallery : null,
                icon: const Icon(Icons.save_alt),
                label: const Text('Save to gallery'),
              ),
            FilledButton.icon(
              key: const ValueKey('export-share'),
              onPressed: ready ? _share : null,
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _preview(ThemeData theme) {
    final border = BoxDecoration(
      border: Border.all(color: theme.colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(8),
    );
    if (!_format.isPng) {
      return Container(
        key: const ValueKey('export-text-preview'),
        constraints: const BoxConstraints(maxHeight: 280),
        decoration: border,
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          child: SelectableText(
            _text(),
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
          ),
        ),
      );
    }
    if (_format == ExportFormat.card && !_photoLoaded) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 420),
      child: Center(
        child: DecoratedBox(
          decoration: border,
          child: SwatchCardPreview(
            key: const ValueKey('export-preview'),
            spec: _spec(),
          ),
        ),
      ),
    );
  }
}
