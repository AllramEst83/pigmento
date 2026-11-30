import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A PNG of [width]×[height] where each pixel's RGBA comes from [paint].
Uint8List pngOf(
  int width,
  int height,
  (int, int, int, int) Function(int x, int y) paint,
) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final (r, g, b, a) = paint(x, y);
      image.setPixelRgba(x, y, r, g, b, a);
    }
  }
  return img.encodePng(image);
}

const fixtureNames = ['cliff_side_sea', 'hote_view', 'town'];

String fixturePath(String name) => 'test/fixtures/photos/$name.jpg';
