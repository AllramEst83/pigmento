import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/export/export_sheet.dart';
import 'package:pigmento/features/export/swatch_card_painter.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_light.dart';

import '../helpers/collection_harness.dart';
import '../helpers/palettes.dart';

SwatchEntry _entry(String code) {
  final i = supracolorSystem.items.firstWhere((i) => i.code == code);
  return SwatchEntry(code: i.code, name: i.name, hex: i.hex);
}

const _sixCodes = ['001', '009', '070', '120', '160', '220'];
const _fourteenCodes = [
  ..._sixCodes,
  '010', '030', '040', '050', '060', '090', '140', '240', //
];

Swatch _swatch(List<SwatchEntry> entries, {bool photo = false}) => Swatch(
  id: 1,
  name: 'Town roofs',
  createdAt: DateTime(2026, 11, 30),
  updatedAt: DateTime(2026, 11, 30),
  systemId: supracolorId,
  source: photo ? SwatchSource.photo : SwatchSource.harmony,
  thumbnail: photo ? '1.jpg' : null,
  entries: entries,
);

/// A deterministic stand-in photo: a 600 × 400 sky-to-sea gradient with a
/// sun.
Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  const rect = ui.Rect.fromLTWH(0, 0, 600, 400);
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [
        ui.Color(0xFFF2B880),
        ui.Color(0xFF2A5D8A),
      ]),
  );
  canvas.drawCircle(
    const ui.Offset(420, 150),
    60,
    ui.Paint()..color = const ui.Color(0xFFFFE9A8),
  );
  return recorder.endRecording().toImage(600, 400);
}

/// The long-named entry shows the ellipsis.
final _longName = SwatchEntry(
  code: '999',
  name: 'Extraordinarily long pencil name here xx',
  hex: '#7A9BB5',
);

// Recorded on Windows with the test font. Regenerate with
// `flutter test --update-goldens test/goldens`.
void main() {
  late ui.Image photo;

  setUpAll(() async => photo = await _photo());
  tearDownAll(() => photo.dispose());

  Future<void> pumpSheet(
    WidgetTester tester,
    Swatch swatch, {
    required double width,
    Set<ExportLabel>? labels,
  }) async {
    setTestView(tester, width, height: 900);
    final db = memoryDatabase();
    if (labels != null) {
      await tester.runAsync(
        () => SettingsRepository(db).setExportLabels(labels),
      );
    }
    addTearDown(() => tearDownApp(tester, db));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...collectionOverrides(db, testSystems()),
          exportPhotoLoaderProvider.overrideWithValue(
            (_) async => photo.clone(),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(graphiteLight),
          home: Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ExportSheet(swatch: swatch),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const views = <(String, double)>[('phone', 400), ('tablet', 1000)];
  for (final (name, width) in views) {
    testWidgets('card with photo, default labels, $name', (tester) async {
      await pumpSheet(
        tester,
        _swatch([for (final c in _sixCodes) _entry(c)], photo: true),
        width: width,
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('swatch_card_${name}_photo.png'),
      );
    });

    testWidgets('card without photo, 14 entries, all labels, $name', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        _swatch([for (final c in _fourteenCodes.skip(1)) _entry(c), _longName]),
        width: width,
        labels: ExportLabel.values.toSet(),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('swatch_card_${name}_no_photo.png'),
      );
    });

    testWidgets('vertical strip, number, name and HEX, $name', (tester) async {
      await pumpSheet(
        tester,
        _swatch([for (final c in _sixCodes) _entry(c)]),
        width: width,
        labels: {ExportLabel.number, ExportLabel.name, ExportLabel.hex},
      );
      await tester.tap(find.byKey(const ValueKey('export-format-strip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('export-vertical')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('swatch_card_${name}_strip_vertical.png'),
      );
    });
  }

  testWidgets('exported card at 1080 px matches the preview painter', (
    tester,
  ) async {
    final image = (await tester.runAsync(() async {
      final spec = SwatchCardSpec(
        kind: CardLayoutKind.card,
        entries: [for (final c in _sixCodes) _entry(c)],
        labels: defaultExportLabels,
        photo: photo,
        footer: "Caran d'Ache Supracolor Soft, colours approximate",
      );
      final codec = await ui.instantiateImageCodec(await renderCardPng(spec));
      return (await codec.getNextFrame()).image;
    }))!;
    addTearDown(image.dispose);
    await expectLater(image, matchesGoldenFile('swatch_card_export.png'));
  });
}
