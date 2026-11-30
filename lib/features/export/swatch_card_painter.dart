import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

import '../../core/color/cielab.dart';
import '../../core/color/srgb.dart';
import '../../core/export/export_labels.dart';
import '../../core/export/swatch_csv.dart' show oneDecimal;
import '../../core/model/swatch.dart';

// Geometry, in exported pixels.

/// Width of an exported card.
const double cardWidth = 1080;

/// The tallest the photo on a card gets; a taller photo is centre-cropped.
const double cardPhotoMaxHeight = 1080;

/// Outer margin around the chips.
const double cardMargin = 24;

/// Gap between chips.
const double chipGap = 12;

/// Height of a chip.
const double chipHeight = 200;

/// Most chips in one card row; more wrap to further rows.
const int chipsPerRowMax = 6;

/// Width of a chip on a strip (cards share [cardWidth] among a row).
const double stripChipWidth = 240;

/// Inner padding of a chip's labels.
const double chipPadding = 12;

const double chipRadius = 12;

/// Font size of the pen number; other labels use [labelFontSize].
const double numberFontSize = 44;
const double labelFontSize = 24;

/// Height of the card footer, and its text size.
const double footerHeight = 64;
const double footerFontSize = 24;

/// Label text is dark on chips lighter than this CIELAB L*, light otherwise.
const double darkLabelAboveLightness = 60;

const Color cardBackground = Color(0xFFFFFFFF);
const Color darkLabelColor = Color(0xFF1A1A1A);
const Color lightLabelColor = Color(0xFFFFFFFF);
const Color footerTextColor = Color(0xFF555555);

/// The footer under a card: `<brand> <system name>, colours approximate`.
String cardFooterText(String brand, String systemName) =>
    '$brand $systemName, colours approximate';

/// What gets drawn.
enum CardLayoutKind { card, stripHorizontal, stripVertical }

/// Whether labels on a chip of [hex] are dark (L* above
/// [darkLabelAboveLightness]).
bool darkLabelsOn(String hex) => Lab.fromHex(hex).l > darkLabelAboveLightness;

/// The lines of text a chip for [entry] shows, in order, for [labels].
List<(ExportLabel, String)> chipLabelLines(
  SwatchEntry entry,
  Set<ExportLabel> labels,
) {
  final lines = <(ExportLabel, String)>[];
  for (final l in ExportLabel.values) {
    if (!labels.contains(l)) continue;
    lines.add((
      l,
      switch (l) {
        ExportLabel.number => entry.code,
        ExportLabel.name => entry.name,
        ExportLabel.hex => entry.hex.toUpperCase(),
        ExportLabel.rgb => _rgbText(entry.hex),
        ExportLabel.lightness => 'L* ${oneDecimal(Lab.fromHex(entry.hex).l)}',
      },
    ));
  }
  return lines;
}

String _rgbText(String hex) {
  final c = Srgb.fromHex(hex);
  int byte(double v) => (v * 255).round();
  return '${byte(c.r)} ${byte(c.g)} ${byte(c.b)}';
}

/// A card or strip to draw: the entries, which labels their chips show and,
/// for a card, the photo and footer.
class SwatchCardSpec {
  const SwatchCardSpec({
    required this.kind,
    required this.entries,
    required this.labels,
    this.photo,
    this.footer = '',
  });

  final CardLayoutKind kind;
  final List<SwatchEntry> entries;
  final Set<ExportLabel> labels;

  /// The swatch photo (cards only). Owned by the caller.
  final ui.Image? photo;

  /// The footer text (cards only).
  final String footer;
}

/// Where everything of a [SwatchCardSpec] goes, in exported pixels.
class SwatchCardLayout {
  SwatchCardLayout._(this.size, this.photoRect, this.chips, this.footerRect);

  factory SwatchCardLayout.of(SwatchCardSpec spec) {
    final n = spec.entries.length;
    switch (spec.kind) {
      case CardLayoutKind.card:
        final photo = spec.photo;
        var photoHeight = 0.0;
        if (photo != null && photo.width > 0 && photo.height > 0) {
          photoHeight = math.min(
            cardPhotoMaxHeight,
            (cardWidth * photo.height / photo.width).roundToDouble(),
          );
        }
        final perRow = math.max(1, math.min(n, chipsPerRowMax));
        final rows = (n / chipsPerRowMax).ceil();
        final chipWidth =
            (cardWidth - 2 * cardMargin - (perRow - 1) * chipGap) / perRow;
        final top = photoHeight + cardMargin;
        final chips = [
          for (var i = 0; i < n; i++)
            Rect.fromLTWH(
              cardMargin + (i % chipsPerRowMax) * (chipWidth + chipGap),
              top + (i ~/ chipsPerRowMax) * (chipHeight + chipGap),
              chipWidth,
              chipHeight,
            ),
        ];
        final chipsBottom = rows == 0
            ? top
            : top + rows * chipHeight + (rows - 1) * chipGap + cardMargin;
        return SwatchCardLayout._(
          Size(cardWidth, chipsBottom + footerHeight),
          photoHeight > 0 ? Rect.fromLTWH(0, 0, cardWidth, photoHeight) : null,
          chips,
          Rect.fromLTWH(0, chipsBottom, cardWidth, footerHeight),
        );
      case CardLayoutKind.stripHorizontal:
      case CardLayoutKind.stripVertical:
        final horizontal = spec.kind == CardLayoutKind.stripHorizontal;
        final chips = [
          for (var i = 0; i < n; i++)
            Rect.fromLTWH(
              cardMargin + (horizontal ? i * (stripChipWidth + chipGap) : 0),
              cardMargin + (horizontal ? 0 : i * (chipHeight + chipGap)),
              stripChipWidth,
              chipHeight,
            ),
        ];
        final along =
            math.max(0, n) * (horizontal ? stripChipWidth : chipHeight) +
            math.max(0, n - 1) * chipGap;
        final across = horizontal ? chipHeight : stripChipWidth;
        final w = 2 * cardMargin + (horizontal ? along : across);
        final h = 2 * cardMargin + (horizontal ? across : along);
        return SwatchCardLayout._(Size(w, h), null, chips, null);
    }
  }

  /// The whole image.
  final Size size;

  /// The photo, or null when there is none.
  final Rect? photoRect;

  /// One rectangle per entry, in entry order.
  final List<Rect> chips;

  /// The footer band, or null for strips.
  final Rect? footerRect;
}

/// Draws a card or strip at export size. The preview and the exported PNG
/// both use it, so they match pixel for pixel at the export scale; it scales
/// to whatever size it is given.
class SwatchCardPainter extends CustomPainter {
  SwatchCardPainter(this.spec) : layout = SwatchCardLayout.of(spec);

  final SwatchCardSpec spec;
  final SwatchCardLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (size != layout.size && layout.size.width > 0) {
      canvas.scale(
        size.width / layout.size.width,
        size.height / layout.size.height,
      );
    }
    canvas.drawRect(Offset.zero & layout.size, Paint()..color = cardBackground);

    final photo = spec.photo;
    final photoRect = layout.photoRect;
    if (photo != null && photoRect != null) {
      // Centre-crop the photo to the (height-capped) rectangle.
      final scale = photoRect.width / photo.width;
      final srcHeight = math.min(
        photo.height.toDouble(),
        photoRect.height / scale,
      );
      final src = Rect.fromLTWH(
        0,
        (photo.height - srcHeight) / 2,
        photo.width.toDouble(),
        srcHeight,
      );
      canvas.drawImageRect(
        photo,
        src,
        photoRect,
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    for (final (i, e) in spec.entries.indexed) {
      _paintChip(canvas, layout.chips[i], e);
    }

    final footer = layout.footerRect;
    if (footer != null && spec.footer.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: spec.footer,
          style: const TextStyle(
            color: footerTextColor,
            fontSize: footerFontSize,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: footer.width - 2 * cardMargin);
      tp.paint(
        canvas,
        Offset(
          footer.left + cardMargin,
          footer.top + (footer.height - tp.height) / 2,
        ),
      );
      tp.dispose();
    }
    canvas.restore();
  }

  void _paintChip(Canvas canvas, Rect rect, SwatchEntry entry) {
    final rrect = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(chipRadius),
    );
    canvas.drawRRect(rrect, Paint()..color = _color(entry.hex));
    // A hairline so white chips stay visible on the white card.
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x1F000000),
    );

    final lines = chipLabelLines(entry, spec.labels);
    if (lines.isEmpty) return;
    final color = darkLabelsOn(entry.hex) ? darkLabelColor : lightLabelColor;
    final maxWidth = math.max(0.0, rect.width - 2 * chipPadding);
    canvas.save();
    canvas.clipRRect(rrect);
    var y = rect.top + chipPadding;
    final bottom = rect.bottom - chipPadding;
    for (final (label, text) in lines) {
      final number = label == ExportLabel.number;
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: number ? numberFontSize : labelFontSize,
            fontWeight: number ? FontWeight.bold : FontWeight.normal,
            height: 1.15,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);
      // Lines that would not fit are left out rather than clipped.
      if (y + tp.height > bottom + 0.5) {
        tp.dispose();
        break;
      }
      tp.paint(canvas, Offset(rect.left + chipPadding, y));
      y += tp.height;
      tp.dispose();
    }
    canvas.restore();
  }

  static Color _color(String hex) {
    final c = Srgb.fromHex(hex);
    return Color.from(alpha: 1, red: c.r, green: c.g, blue: c.b);
  }

  @override
  bool shouldRepaint(SwatchCardPainter old) =>
      old.spec.kind != spec.kind ||
      old.spec.photo != spec.photo ||
      old.spec.footer != spec.footer ||
      !_sameSet(old.spec.labels, spec.labels) ||
      !_sameList(old.spec.entries, spec.entries);

  static bool _sameSet<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);

  static bool _sameList<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Renders [spec] at export size (cards are [cardWidth] px wide) and encodes
/// it as PNG. The bytes come straight from [ui.Image.toByteData], so they
/// carry no EXIF or text chunks.
Future<Uint8List> renderCardPng(SwatchCardSpec spec) async {
  final painter = SwatchCardPainter(spec);
  final size = painter.layout.size;
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    size.width.ceil().clamp(1, 1 << 15),
    size.height.ceil().clamp(1, 1 << 15),
  );
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('PNG encoding failed');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}
