import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/features/export/swatch_card_painter.dart';

import '../helpers/png_chunks.dart';

List<SwatchEntry> _entries(int n) => [
  for (var i = 0; i < n; i++)
    SwatchEntry(
      code: (i + 1).toString().padLeft(3, '0'),
      name: 'Pencil $i',
      hex: i.isEven ? '#FFFFFF' : '#1A1A1A',
    ),
];

/// A solid [w] × [h] image of [color].
Future<ui.Image> _solid(int w, int h, ui.Color color) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..color = color,
  );
  return recorder.endRecording().toImage(w, h);
}

void main() {
  group('layout', () {
    test('card: 6 chips in one row at the spec width, footer below', () {
      final l = SwatchCardLayout.of(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: _entries(6),
          labels: defaultExportLabels,
        ),
      );
      const w = (1080 - 2 * 24 - 5 * 12) / 6;
      expect(l.size, const ui.Size(1080, 24 + 200 + 24 + 64));
      expect(l.photoRect, isNull);
      expect(l.chips, hasLength(6));
      for (final (i, c) in l.chips.indexed) {
        expect(c.width, closeTo(w, 1e-9));
        expect(c.height, 200);
        expect(c.top, 24);
        expect(c.left, closeTo(24 + i * (w + 12), 1e-9));
      }
      expect(l.chips.last.right, closeTo(1080 - 24, 1e-9));
      expect(l.footerRect, const ui.Rect.fromLTWH(0, 248, 1080, 64));
    });

    test('14 entries wrap to 3 rows of at most 6; nothing clipped', () {
      final l = SwatchCardLayout.of(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: _entries(14),
          labels: defaultExportLabels,
        ),
      );
      final tops = l.chips.map((c) => c.top).toSet().toList()..sort();
      expect(tops, [24, 236, 448]);
      for (final top in tops) {
        expect(l.chips.where((c) => c.top == top).length, lessThanOrEqualTo(6));
      }
      final bounds = ui.Offset.zero & l.size;
      for (final c in l.chips) {
        expect(bounds.contains(c.topLeft) && c.right <= 1080, isTrue);
        expect(c.bottom, lessThanOrEqualTo(l.footerRect!.top));
      }
    });

    test('fewer than 6 entries share the row', () {
      final l = SwatchCardLayout.of(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: _entries(2),
          labels: defaultExportLabels,
        ),
      );
      expect(l.chips.first.width, (1080 - 48 - 12) / 2);
    });

    test('photo keeps its aspect ratio and is capped at 1080 high', () async {
      final wide = await _solid(300, 200, const ui.Color(0xFF336699));
      final tall = await _solid(100, 400, const ui.Color(0xFF336699));
      SwatchCardLayout of(ui.Image p) => SwatchCardLayout.of(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: _entries(1),
          labels: defaultExportLabels,
          photo: p,
        ),
      );
      expect(of(wide).photoRect, const ui.Rect.fromLTWH(0, 0, 1080, 720));
      expect(of(tall).photoRect, const ui.Rect.fromLTWH(0, 0, 1080, 1080));
      expect(of(wide).chips.single.top, 720 + 24);
      wide.dispose();
      tall.dispose();
    });

    test('strips: one row or one column of chips, no footer', () {
      for (final vertical in [false, true]) {
        final l = SwatchCardLayout.of(
          SwatchCardSpec(
            kind: vertical
                ? CardLayoutKind.stripVertical
                : CardLayoutKind.stripHorizontal,
            entries: _entries(5),
            labels: defaultExportLabels,
          ),
        );
        expect(l.footerRect, isNull);
        expect(l.photoRect, isNull);
        expect(
          l.chips.map((c) => vertical ? c.left : c.top).toSet(),
          hasLength(1),
        );
        expect(
          l.chips.map((c) => vertical ? c.top : c.left).toSet(),
          hasLength(5),
        );
      }
    });
  });

  group('labels', () {
    test('labels sit on paper under the colour, so cells grow with them', () {
      expect(chipCellHeight(defaultExportLabels), chipHeight);
      final all = ExportLabel.values.toSet();
      expect(
        chipCellHeight(all),
        minChipColorHeight + chipLabelsHeight(all),
      );
      expect(chipCellHeight(all), greaterThan(chipHeight));
      final l = SwatchCardLayout.of(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: _entries(2),
          labels: all,
        ),
      );
      expect(l.chips.first.height, chipCellHeight(all));
      // Inks are the paper roles in every theme.
      expect(cardBackground, const ui.Color(0xFFFFFFFF));
      expect(paperInk, const ui.Color(0xFF16181B));
    });

    test('lines follow the toggles in a fixed order', () {
      const e = SwatchEntry(code: '070', name: 'Scarlet', hex: '#ff0000');
      expect(chipLabelLines(e, defaultExportLabels), [
        (ExportLabel.number, '070'),
      ]);
      expect(chipLabelLines(e, {}), isEmpty);
      expect(chipLabelLines(e, ExportLabel.values.toSet()), [
        (ExportLabel.number, '070'),
        (ExportLabel.name, 'Scarlet'),
        (ExportLabel.hex, '#FF0000'),
        (ExportLabel.rgb, '255 0 0'),
        (ExportLabel.lightness, 'L* 53.2'),
      ]);
    });

    test('footer text', () {
      expect(
        cardFooterText("Caran d'Ache", 'Supracolor Soft'),
        "Caran d'Ache Supracolor Soft, colours approximate",
      );
    });
  });

  group('shouldRepaint', () {
    test('only when labels, footer, photo, kind or entries change', () async {
      final photo = await _solid(30, 20, const ui.Color(0xFF336699));
      final other = await _solid(30, 20, const ui.Color(0xFF336699));
      SwatchCardPainter painter({
        Set<ExportLabel> labels = defaultExportLabels,
        String footer = 'f',
        ui.Image? image,
      }) => SwatchCardPainter(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: _entries(3),
          labels: labels,
          photo: image ?? photo,
          footer: footer,
        ),
      );
      final base = painter();
      expect(painter().shouldRepaint(base), isFalse);
      expect(
        painter(labels: {ExportLabel.number}).shouldRepaint(base),
        isFalse,
      );
      expect(
        painter(labels: {ExportLabel.number, ExportLabel.hex})
            .shouldRepaint(base),
        isTrue,
      );
      expect(painter(labels: {}).shouldRepaint(base), isTrue);
      expect(painter(footer: 'g').shouldRepaint(base), isTrue);
      expect(painter(image: other).shouldRepaint(base), isTrue);
      photo.dispose();
      other.dispose();
    });
  });

  testWidgets('renderCardPng: 1080 wide PNG with no metadata chunks', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final photo = await _solid(300, 200, const ui.Color(0xFF336699));
      final entries = [
        ..._entries(5),
        SwatchEntry(code: '999', name: 'N' * 40, hex: '#808080'),
      ];
      final png = await renderCardPng(
        SwatchCardSpec(
          kind: CardLayoutKind.card,
          entries: entries,
          labels: ExportLabel.values.toSet(),
          photo: photo,
          footer: 'Brand System, colours approximate',
        ),
      );
      photo.dispose();
      final types = pngChunkTypes(png);
      expect(types.first, 'IHDR');
      expect(types.toSet().intersection(metadataChunkTypes), isEmpty);
      final decoded = img.decodePng(png)!;
      expect(decoded.width, 1080);
      final cell = chipCellHeight(ExportLabel.values.toSet());
      expect(decoded.height, (720 + 24 + cell + 24 + 64).ceil());
      // The photo fills the top; the first chip is white.
      final p = decoded.getPixel(540, 360);
      expect([p.r, p.g, p.b], [0x33, 0x66, 0x99]);
      // Inside the colour block (labels sit on paper below it).
      final chip = decoded.getPixel(30 + 100, 720 + 24 + 60);
      expect([chip.r, chip.g, chip.b], [255, 255, 255]);
    });
  });
}
