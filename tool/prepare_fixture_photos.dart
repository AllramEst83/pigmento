// Prepares the small fixture photos the extraction tests decode.
//
// Usage: dart run tool/prepare_fixture_photos.dart
//
// Reads every JPEG in test/fixtures/photo_src/ (the user's own photos, never
// modified) and writes test/fixtures/photos/<name>.jpg: the stored pixels
// downscaled so the long side is at most 512 px, with every EXIF field
// dropped except orientation and no ICC profile. The output is
// deterministic, so re-running it on unchanged sources leaves the files
// byte-identical (and unwritten).
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const photoSourceDir = 'test/fixtures/photo_src';
const photoFixtureDir = 'test/fixtures/photos';
const fixtureLongSide = 512;
const fixtureJpegQuality = 90;

void main() {
  final sources =
      Directory(photoSourceDir)
          .listSync()
          .whereType<File>()
          .where(
            (f) => RegExp(r'\.jpe?g$', caseSensitive: false).hasMatch(f.path),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (sources.isEmpty) {
    stderr.writeln('No JPEG sources in $photoSourceDir; refusing to continue.');
    exitCode = 1;
    return;
  }
  Directory(photoFixtureDir).createSync(recursive: true);
  for (final source in sources) {
    final name = source.uri.pathSegments.last.replaceFirst(
      RegExp(r'\.jpe?g$', caseSensitive: false),
      '',
    );
    final out = File('$photoFixtureDir/$name.jpg');
    final bytes = prepareFixturePhoto(source.readAsBytesSync());
    if (out.existsSync() && _sameBytes(out.readAsBytesSync(), bytes)) {
      stdout.writeln('Unchanged ${out.path}');
      continue;
    }
    out.writeAsBytesSync(bytes);
    stdout.writeln('Wrote ${out.path}');
  }
}

/// Downscales the stored (un-rotated) pixels of [jpeg] to at most
/// [fixtureLongSide] on the long side and re-encodes it, keeping only the
/// EXIF orientation tag. Throws [FormatException] if [jpeg] is not a JPEG.
Uint8List prepareFixturePhoto(Uint8List jpeg) {
  final decoded = img.decodeJpg(jpeg);
  if (decoded == null) throw const FormatException('Not a JPEG');
  final orientation = decoded.exif.imageIfd.orientation;

  final longSide = decoded.width > decoded.height
      ? decoded.width
      : decoded.height;
  var resized = decoded;
  if (longSide > fixtureLongSide) {
    final landscape = decoded.width >= decoded.height;
    resized = img.copyResize(
      decoded,
      width: landscape ? fixtureLongSide : null,
      height: landscape ? null : fixtureLongSide,
      interpolation: img.Interpolation.average,
    );
  }

  final exif = img.ExifData();
  if (orientation != null) exif.imageIfd.orientation = orientation;
  resized
    ..exif = exif
    ..iccProfile = null
    ..textData = null;
  return img.encodeJpg(resized, quality: fixtureJpegQuality);
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
