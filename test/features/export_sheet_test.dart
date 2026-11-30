import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/export/export_file_name.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/export/swatch_csv.dart';
import 'package:pigmento/core/export/swatch_json.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/features/export/export_sheet.dart';
import 'package:pigmento/features/export/exporter.dart';
import 'package:pigmento/features/export/swatch_card_painter.dart';
import 'package:pigmento/features/swatches/swatch_detail_screen.dart';
import 'package:pigmento/ui/theme.dart';

import '../helpers/collection_harness.dart';
import '../helpers/palettes.dart';
import '../helpers/png_chunks.dart';

ColorItem _item(String code) =>
    supracolorSystem.items.firstWhere((i) => i.code == code);

SwatchEntry _entry(String code, {String? original}) {
  final i = _item(code);
  return SwatchEntry(
    code: i.code,
    name: i.name,
    hex: i.hex,
    originalHex: original,
  );
}

final _six = [
  _entry('001', original: '#FAFAFA'),
  _entry('009', original: '#101010'),
  _entry('070', original: '#DB1F26'),
  _entry('120', original: '#2A1B5A'),
  _entry('160'),
  _entry('220', original: '#3A7A3A'),
];

/// A shared file as the fake saw it while the share sheet was "open".
class _Shared {
  _Shared(this.path, this.mimeType, this.bytes);

  final String path;
  final String mimeType;
  final Uint8List bytes;

  String get name => path.split(RegExp(r'[\\/]')).last;
}

class _FakeExporter implements Exporter {
  final shared = <_Shared>[];
  final saved = <(Uint8List, String)>[];
  Object? shareError;
  Object? galleryError;
  int calls = 0;

  @override
  Future<void> shareFile(File file, {required String mimeType}) async {
    calls++;
    if (shareError case final e?) throw e;
    shared.add(_Shared(file.path, mimeType, file.readAsBytesSync()));
  }

  @override
  Future<void> saveToGallery(Uint8List png, {required String name}) async {
    calls++;
    if (galleryError case final e?) throw e;
    saved.add((png, name));
  }
}

class _Harness {
  _Harness(this.db, this.exporter, this.temp, this.id);

  final AppDatabase db;
  final _FakeExporter exporter;
  final Directory temp;
  final int id;

  SettingsRepository get settings => SettingsRepository(db);
}

/// Seeds a swatch named [name] with [entries] (and, with [photo], a
/// thumbnail decoded as [photo]), pumps its detail screen and opens the
/// Export sheet.
Future<_Harness> _pump(
  WidgetTester tester, {
  String name = 'Town roofs',
  List<SwatchEntry>? entries,
  ui.Image? photo,
  Uint8List? thumbnail,
  double width = 400,
}) async {
  setTestView(tester, width, height: 1400);
  final db = memoryDatabase();
  final dir = Directory.systemTemp.createTempSync('pigmento_export_lib_');
  final temp = Directory.systemTemp.createTempSync('pigmento_export_tmp_');
  addTearDown(() {
    dir.deleteSync(recursive: true);
    temp.deleteSync(recursive: true);
  });
  final exporter = _FakeExporter();
  late int id;
  await tester.runAsync(() async {
    await CollectionRepository(
      db,
      testSystems(),
    ).setBase(supracolorId, 'box-12');
    id = await SwatchRepository(db, directory: () async => dir).create(
      name: name,
      systemId: supracolorId,
      source: photo == null && thumbnail == null
          ? SwatchSource.picks
          : SwatchSource.photo,
      entries: entries ?? _six,
      thumbnail:
          thumbnail ??
          (photo == null
              ? null
              : img.encodeJpg(img.Image(width: 3, height: 2))),
    );
  });
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...collectionOverrides(db, testSystems()),
        swatchDirectoryProvider.overrideWithValue(() async => dir),
        exporterProvider.overrideWithValue(exporter),
        exportTempDirectoryProvider.overrideWithValue(() async => temp),
        if (thumbnail == null)
          exportPhotoLoaderProvider.overrideWithValue(
            (_) async => photo?.clone(),
          ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: SwatchDetailScreen(id: id),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('swatch-export')));
  if (thumbnail == null) {
    await tester.pumpAndSettle();
  } else {
    // The real loader's spinner never settles; let the sheet animate in and
    // the test wait for the photo.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
  expect(find.byKey(const ValueKey('export-sheet')), findsOneWidget);
  return _Harness(db, exporter, temp, id);
}

/// Lets real async work (rendering, file IO) run until [done].
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(done(), isTrue, reason: 'timed out');
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

bool _shareEnabled(WidgetTester tester) =>
    tester
        .widget<FilledButton>(find.byKey(const ValueKey('export-share')))
        .onPressed !=
    null;

/// Shares the current format and waits until the sheet is idle again.
Future<void> _share(WidgetTester tester, _Harness h) async {
  final before = h.exporter.calls;
  await _tapKey(tester, 'export-share');
  await _until(
    tester,
    () => h.exporter.calls > before && _shareEnabled(tester),
  );
  await tester.pump();
}

Future<void> _gallery(WidgetTester tester, _Harness h) async {
  final before = h.exporter.calls;
  await _tapKey(tester, 'export-gallery');
  await _until(
    tester,
    () => h.exporter.calls > before && _shareEnabled(tester),
  );
  await tester.pump();
}

void _expectNoMetadata(Uint8List png) {
  final types = pngChunkTypes(png);
  expect(types.first, 'IHDR');
  expect(types.toSet().intersection(metadataChunkTypes), isEmpty);
}

bool _selected(WidgetTester tester, ExportLabel l) => tester
    .widget<FilterChip>(find.byKey(ValueKey('export-label-${l.name}')))
    .selected;

void main() {
  testWidgets('card with default labels: 1080 px PNG, number only, footer; '
      'file named after the swatch and deleted after sharing', (tester) async {
    final h = await _pump(tester);
    expect(find.byKey(const ValueKey('export-preview')), findsOneWidget);
    for (final l in ExportLabel.values) {
      expect(_selected(tester, l), l == ExportLabel.number);
    }
    final preview = tester.widget<SwatchCardPreview>(
      find.byKey(const ValueKey('export-preview')),
    );
    expect(preview.spec.labels, {ExportLabel.number});
    expect(
      preview.spec.footer,
      "Caran d'Ache Supracolor Soft, colours approximate",
    );
    expect(preview.spec.entries, _six);

    await _share(tester, h);
    final s = h.exporter.shared.single;
    expect(s.name, 'Town roofs.png');
    expect(s.mimeType, 'image/png');
    expect(s.path, startsWith(h.temp.path));
    _expectNoMetadata(s.bytes);
    final decoded = img.decodePng(s.bytes)!;
    expect(decoded.width, 1080);
    expect(decoded.height, 24 + 200 + 24 + 64);
    await _until(tester, () => !File(s.path).existsSync());
    expect(h.temp.listSync(), isEmpty);
  });

  testWidgets('card with a photo: the photo spans the top', (tester) async {
    final photo = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        const ui.Rect.fromLTWH(0, 0, 300, 200),
        ui.Paint()..color = const ui.Color(0xFF336699),
      );
      return recorder.endRecording().toImage(300, 200);
    }))!;
    addTearDown(photo.dispose);
    final h = await _pump(tester, photo: photo);
    await _until(tester, _HasPhoto(tester).call);
    await _share(tester, h);
    final png = h.exporter.shared.single.bytes;
    _expectNoMetadata(png);
    final decoded = img.decodePng(png)!;
    expect(decoded.width, 1080);
    expect(decoded.height, 720 + 24 + 200 + 24 + 64);
    final p = decoded.getPixel(540, 300);
    expect([p.r, p.g, p.b], [0x33, 0x66, 0x99]);
  });

  testWidgets('card from the real thumbnail file: photo band included', (
    tester,
  ) async {
    // A 300 × 200 JPEG, read and decoded by the real photo loader.
    final jpeg = img.encodeJpg(
      img.Image(width: 300, height: 200)
        ..clear(img.ColorRgb8(0x33, 0x66, 0x99)),
    );
    final h = await _pump(tester, thumbnail: jpeg);
    await _until(tester, _HasPhoto(tester).call);
    await _share(tester, h);
    final png = h.exporter.shared.single.bytes;
    _expectNoMetadata(png);
    final decoded = img.decodePng(png)!;
    expect(decoded.width, 1080);
    expect(decoded.height, 720 + 24 + 200 + 24 + 64);
  });

  testWidgets('label toggles show on the preview and persist', (tester) async {
    final h = await _pump(tester);
    for (final l in [
      ExportLabel.number,
      ExportLabel.name,
      ExportLabel.hex,
      ExportLabel.rgb,
      ExportLabel.lightness,
    ]) {
      await _tapKey(tester, 'export-label-${l.name}');
    }
    await tester.pumpAndSettle();
    const want = {
      ExportLabel.name,
      ExportLabel.hex,
      ExportLabel.rgb,
      ExportLabel.lightness,
    };
    expect(
      tester
          .widget<SwatchCardPreview>(
            find.byKey(const ValueKey('export-preview')),
          )
          .spec
          .labels,
      want,
    );
    final stored = await tester.runAsync(() => h.settings.exportLabels());
    expect(stored, want);

    // Reopened, the sheet starts from the stored labels.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-sheet')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('swatch-export')));
    await tester.pumpAndSettle();
    for (final l in ExportLabel.values) {
      expect(_selected(tester, l), want.contains(l), reason: l.name);
    }
  });

  testWidgets('all labels off: plain chips still export', (tester) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-label-number');
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => h.settings.exportLabels()), isEmpty);
    await _share(tester, h);
    _expectNoMetadata(h.exporter.shared.single.bytes);
  });

  testWidgets('strip: horizontal is one row, vertical one column', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-strip');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-orientation')), findsOneWidget);
    SwatchCardSpec spec() => tester
        .widget<SwatchCardPreview>(find.byKey(const ValueKey('export-preview')))
        .spec;
    expect(spec().kind, CardLayoutKind.stripHorizontal);
    expect(spec().photo, isNull);
    await _share(tester, h);
    final horizontal = img.decodePng(h.exporter.shared.last.bytes)!;
    expect(horizontal.height, 248);
    expect(horizontal.width, 48 + 6 * 240 + 5 * 12);

    await _tapKey(tester, 'export-vertical');
    await tester.pumpAndSettle();
    expect(spec().kind, CardLayoutKind.stripVertical);
    await _share(tester, h);
    final vertical = h.exporter.shared.last.bytes;
    _expectNoMetadata(vertical);
    final decoded = img.decodePng(vertical)!;
    expect(decoded.width, 288);
    expect(decoded.height, 48 + 6 * 200 + 5 * 12);
    expect(h.exporter.shared.last.name, 'Town roofs.png');
  });

  testWidgets('CSV: quoted, blank photo hex and ΔE, UTF-8 without BOM', (
    tester,
  ) async {
    final entries = [
      const SwatchEntry(
        code: '070',
        name: 'Red, "scarlet"',
        hex: '#C0392B',
        originalHex: '#D04030',
      ),
      _entry('009'),
    ];
    final h = await _pump(tester, name: 'Sea/cliffs: "dusk"', entries: entries);
    await _tapKey(tester, 'export-format-csv');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-gallery')), findsNothing);
    expect(find.byKey(const ValueKey('export-label-name')), findsNothing);
    expect(find.byKey(const ValueKey('export-text-preview')), findsOneWidget);
    await _share(tester, h);
    final s = h.exporter.shared.single;
    expect(s.name, 'Sea_cliffs_ _dusk_.csv');
    expect(s.name, exportFileName('Sea/cliffs: "dusk"', 'csv'));
    expect(s.mimeType, 'text/csv');
    expect(s.bytes.take(3), isNot([0xEF, 0xBB, 0xBF]));
    final text = utf8.decode(s.bytes);
    final swatch = await tester.runAsync(
      () => SwatchRepository(h.db, directory: () async => h.temp).get(h.id),
    );
    expect(text, exportSwatchCsv(swatch!));
    final lines = text.split('\r\n');
    expect(lines[1], startsWith('070,"Red, ""scarlet""",#C0392B,'));
    expect(lines[2], endsWith(',,'));
  });

  testWidgets('JSON: the full swatch, parsing back to the same swatch', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-json');
    await tester.pumpAndSettle();
    await _share(tester, h);
    final s = h.exporter.shared.single;
    expect(s.name, 'Town roofs.json');
    expect(s.mimeType, 'application/json');
    final swatch = (await tester.runAsync(
      () => SwatchRepository(h.db, directory: () async => h.temp).get(h.id),
    ))!;
    final parsed = parseSwatchJson(utf8.decode(s.bytes));
    expect(parsed.name, swatch.name);
    expect(parsed.entries, swatch.entries);
    expect(parsed.createdAt, swatch.createdAt);
  });

  testWidgets('share failure: "Couldn\'t export" and no file left', (
    tester,
  ) async {
    final h = await _pump(tester);
    h.exporter.shareError = Exception('boom');
    await _share(tester, h);
    await tester.pump();
    expect(find.text(exportFailedMessage), findsOneWidget);
    await _until(tester, () => h.temp.listSync().isEmpty);
  });

  testWidgets('save to gallery: PNG bytes without metadata, then snackbar', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _gallery(tester, h);
    final (png, name) = h.exporter.saved.single;
    expect(name, 'Town roofs');
    _expectNoMetadata(png);
    expect(img.decodePng(png)!.width, 1080);
    expect(find.text(savedToGalleryMessage), findsOneWidget);
  });

  testWidgets('save to gallery: permission denied and failure snackbars', (
    tester,
  ) async {
    final h = await _pump(tester);
    h.exporter.galleryError = const GalleryPermissionDenied();
    await _gallery(tester, h);
    expect(find.text(galleryDeniedMessage), findsOneWidget);

    h.exporter.galleryError = Exception('disk full');
    await _gallery(tester, h);
    // The first snackbar animates out before the next shows.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(galleryFailedMessage), findsOneWidget);
    expect(h.exporter.saved, isEmpty);
  });
}

/// Whether the card preview has its photo.
class _HasPhoto {
  _HasPhoto(this.tester);

  final WidgetTester tester;

  bool call() {
    final f = find.byKey(const ValueKey('export-preview'));
    if (f.evaluate().isEmpty) return false;
    return tester.widget<SwatchCardPreview>(f).spec.photo != null;
  }
}
