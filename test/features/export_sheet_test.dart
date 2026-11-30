import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/export/export_file_name.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/export/pdf_page_size.dart';
import 'package:pigmento/core/export/swatch_ase.dart';
import 'package:pigmento/core/export/swatch_csv.dart';
import 'package:pigmento/core/export/swatch_gpl.dart';
import 'package:pigmento/core/export/swatch_json.dart';
import 'package:pigmento/core/model/active_palette.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/core/model/user_collection.dart';
import 'package:pigmento/core/shopping/shopping_list.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/features/export/export_sheet.dart';
import 'package:pigmento/features/export/exporter.dart';
import 'package:pigmento/features/export/swatch_card_painter.dart';
import 'package:pigmento/features/export/swatch_pdf.dart';
import 'package:pigmento/features/swatches/swatch_detail_screen.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_light.dart';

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
  List<Override> overrides = const [],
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
        ...overrides,
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(graphiteLight),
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

/// [pdf] as Latin-1 text with every Flate stream inflated and appended, so
/// a search sees the content (images included), not compressed bytes.
String _inflatedPdf(Uint8List pdf) {
  final raw = latin1.decode(pdf);
  final out = StringBuffer(raw);
  for (final m in RegExp(r'stream\r?\n').allMatches(raw)) {
    final end = raw.indexOf('endstream', m.end);
    if (end < 0) continue;
    try {
      out.write(latin1.decode(zlib.decode(pdf.sublist(m.end, end))));
    } on Object {
      // Not a Flate stream; its raw bytes are already searched.
    }
  }
  return out.toString();
}

/// Width and height of every page's MediaBox found in [text].
List<(double, double)> _mediaBoxes(String text) => [
  for (final m in RegExp(
    r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]',
  ).allMatches(text))
    (double.parse(m.group(1)!), double.parse(m.group(2)!)),
];

String _pdfSummary(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('export-pdf-summary'))).data!;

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

  testWidgets('GPL: text/plain .gpl, the palette text, LF, no BOM', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-gpl');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-gallery')), findsNothing);
    expect(find.byKey(const ValueKey('export-label-name')), findsNothing);
    expect(find.byKey(const ValueKey('export-text-preview')), findsOneWidget);
    await _share(tester, h);
    final s = h.exporter.shared.single;
    expect(s.name, 'Town roofs.gpl');
    expect(s.mimeType, 'text/plain');
    expect(s.bytes.take(3), isNot([0xEF, 0xBB, 0xBF]));
    final swatch = (await tester.runAsync(
      () => SwatchRepository(h.db, directory: () async => h.temp).get(h.id),
    ))!;
    final text = utf8.decode(s.bytes);
    expect(text, exportSwatchGpl(swatch));
    expect(text, startsWith('GIMP Palette\nName: Town roofs\n'));
    expect(text.trimRight().split('\n'), hasLength(4 + _six.length));
  });

  testWidgets('ASE: application/octet-stream .ase with the palette bytes', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-ase');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-gallery')), findsNothing);
    expect(find.text('Adobe Swatch Exchange, 6 colours'), findsOneWidget);
    await _share(tester, h);
    final s = h.exporter.shared.single;
    expect(s.name, 'Town roofs.ase');
    expect(s.mimeType, 'application/octet-stream');
    final swatch = (await tester.runAsync(
      () => SwatchRepository(h.db, directory: () async => h.temp).get(h.id),
    ))!;
    expect(s.bytes, exportSwatchAse(swatch));
  });

  testWidgets('PDF: A4 by default, application/pdf .pdf, page summary', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-pdf');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-gallery')), findsNothing);
    expect(find.byKey(const ValueKey('export-label-name')), findsNothing);
    expect(find.byKey(const ValueKey('export-page-size')), findsOneWidget);
    await _until(tester, () => _pdfSummary(tester) == 'A4 PDF, 1 page');
    await _share(tester, h);
    final s = h.exporter.shared.single;
    expect(s.name, 'Town roofs.pdf');
    expect(s.mimeType, 'application/pdf');
    expect(latin1.decode(s.bytes.sublist(0, 4)), '%PDF');
    final text = _inflatedPdf(s.bytes);
    expect(text.contains('Exif'), isFalse);
    final box = _mediaBoxes(text).single;
    expect(box.$1, closeTo(595.28, 0.01));
    expect(box.$2, closeTo(841.89, 0.01));
    await _until(tester, () => h.temp.listSync().isEmpty);
  });

  testWidgets('PDF from a thumbnail with EXIF: the photo goes in, the EXIF '
      'does not', (tester) async {
    final photo = img.Image(width: 300, height: 200)
      ..clear(img.ColorRgb8(0x33, 0x66, 0x99));
    photo.exif.imageIfd['Make'] = img.IfdValueAscii('SecretCam');
    final jpeg = img.encodeJpg(photo);
    expect(latin1.decode(jpeg).contains('Exif'), isTrue);
    final h = await _pump(tester, thumbnail: jpeg);
    await _until(tester, _HasPhoto(tester).call);
    await _tapKey(tester, 'export-format-pdf');
    await tester.pump();
    await _until(tester, () => _shareEnabled(tester));
    await _share(tester, h);
    final text = _inflatedPdf(h.exporter.shared.single.bytes);
    expect(RegExp(r'/Subtype\s*/Image').hasMatch(text), isTrue);
    expect(text.contains('Exif'), isFalse);
    expect(text.contains('SecretCam'), isFalse);
  });

  testWidgets('PDF: the A5 choice persists and gives A5 pages', (tester) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-pdf');
    await tester.pumpAndSettle();
    await _tapKey(tester, 'export-page-a5');
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync(() => h.settings.pdfPageSize()),
      PdfPageSize.a5,
    );
    await _until(tester, () => _pdfSummary(tester) == 'A5 PDF, 1 page');

    // Reopened, the sheet starts from the stored size.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-sheet')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('swatch-export')));
    await tester.pumpAndSettle();
    await _tapKey(tester, 'export-format-pdf');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SegmentedButton<PdfPageSize>>(
            find.byKey(const ValueKey('export-page-size')),
          )
          .selected,
      {PdfPageSize.a5},
    );
    await _share(tester, h);
    final text = _inflatedPdf(h.exporter.shared.single.bytes);
    final box = _mediaBoxes(text).single;
    expect(box.$1, closeTo(419.53, 0.01));
    expect(box.$2, closeTo(595.28, 0.01));
  });

  testWidgets('PDF: 40 entries on A5 run over several pages', (tester) async {
    final entries = [
      for (final i in supracolorSystem.items.take(40))
        SwatchEntry(code: i.code, name: i.name, hex: i.hex),
    ];
    final h = await _pump(tester, entries: entries);
    await _tapKey(tester, 'export-format-pdf');
    await tester.pumpAndSettle();
    await _tapKey(tester, 'export-page-a5');
    await tester.pump();
    await _until(
      tester,
      () => RegExp(r'^A5 PDF, [2-9] pages$').hasMatch(_pdfSummary(tester)),
    );
    await _share(tester, h);
    final text = _inflatedPdf(h.exporter.shared.single.bytes);
    expect(_mediaBoxes(text).length, greaterThanOrEqualTo(2));
  });

  testWidgets('PDF spec: footer, the unowned entry and better matches', (
    tester,
  ) async {
    // An unowned pencil (the harness owns box 12) whose own colour no owned
    // pencil matches closely, saved against that colour.
    final owned = activePalette(
      supracolorSystem,
      UserCollection(systemId: supracolorId, baseSetId: 'box-12'),
      const [],
    );
    final ownedCodes = {for (final p in owned) p.code};
    final unowned = supracolorSystem.items.firstWhere(
      (i) =>
          !ownedCodes.contains(i.code) &&
          buildShoppingList(
            targets: [ShoppingTarget.fromHex(i.hex)],
            palette: owned,
            catalogue: supracolorSystem.items,
          ).isNotEmpty,
    );
    final specs = <SwatchPdfSpec>[];
    final h = await _pump(
      tester,
      entries: [
        _entry(owned.first.code),
        SwatchEntry(
          code: unowned.code,
          name: unowned.name,
          hex: unowned.hex,
          originalHex: unowned.hex,
        ),
      ],
      overrides: [
        swatchPdfRendererProvider.overrideWithValue((spec, fonts) {
          specs.add(spec);
          return renderSwatchPdf(spec, fonts: fonts);
        }),
      ],
    );
    await _tapKey(tester, 'export-format-pdf');
    await tester.pumpAndSettle();
    await _share(tester, h);
    final spec = specs.last;
    expect(spec.footer, "Caran d'Ache Supracolor Soft, colours approximate");
    expect(spec.title, 'Town roofs');
    expect(spec.pageSize, PdfPageSize.a4);
    expect(spec.notOwned.map((i) => i.code), [unowned.code]);
    expect(spec.betterMatches.map((i) => i.code), contains(unowned.code));
    expect(spec.betterMatches.first.detail, contains('→'));
  });

  testWidgets('at 360 dp every format is on screen without scrolling', (
    tester,
  ) async {
    await _pump(tester, width: 360);
    final screen =
        Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    for (final f in ExportFormat.values) {
      final rect = tester.getRect(
        find.byKey(ValueKey('export-format-${f.name}')),
      );
      expect(screen.contains(rect.topLeft), isTrue, reason: f.name);
      expect(
        screen.contains(rect.bottomRight - const Offset(1, 1)),
        isTrue,
        reason: f.name,
      );
    }
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('export-format')),
        matching: find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
      ),
      findsNothing,
    );
  });

  testWidgets("PDF share failure: the existing \"Couldn't export\"", (
    tester,
  ) async {
    final h = await _pump(tester);
    await _tapKey(tester, 'export-format-pdf');
    await tester.pumpAndSettle();
    h.exporter.shareError = Exception('boom');
    await _share(tester, h);
    await tester.pump();
    expect(find.text(exportFailedMessage), findsOneWidget);
    await _until(tester, () => h.temp.listSync().isEmpty);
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
