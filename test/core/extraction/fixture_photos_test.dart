import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/extraction/extraction_constants.dart';
import 'package:pigmento/core/extraction/extractor.dart';

import 'test_images.dart';

/// Snapshots are regenerated only with UPDATE_SNAPSHOTS=1.
final bool _update = Platform.environment['UPDATE_SNAPSHOTS'] == '1';

String _snapshotPath(String name) => 'test/fixtures/photos/$name.snapshot.json';

String _f(double v) => v.toStringAsFixed(6);

String _encode(ExtractionResult r) =>
    '${const JsonEncoder.withIndent('  ').convert([
      for (final c in r.colors) {'hex': c.original.toHex(), 'l': _f(c.original.l), 'a': _f(c.original.a), 'b': _f(c.original.b), 'prominence': _f(c.prominence), 'x': _f(c.x), 'y': _f(c.y)},
    ])}\n';

void main() {
  for (final name in fixtureNames) {
    group(name, () {
      final bytes = File(fixturePath(name)).readAsBytesSync();

      test('count 6, Dominant: valid palette equal to the snapshot', () {
        final r = extract(bytes, ExtractionRequest(count: 6));
        final colors = r.colors;
        expect(colors, hasLength(6));
        var sum = 0.0;
        for (var i = 0; i < colors.length; i++) {
          final p = colors[i].prominence;
          expect(p, greaterThan(0));
          expect(p, lessThanOrEqualTo(1));
          sum += p;
          if (i > 0) {
            expect(p, lessThanOrEqualTo(colors[i - 1].prominence));
          }
          expect(colors[i].x, inInclusiveRange(0, 1));
          expect(colors[i].y, inInclusiveRange(0, 1));
          expect(colors[i].locked, isFalse);
          expect(colors[i].original.isInGamut, isTrue);
          for (var j = 0; j < i; j++) {
            expect(
              ciede2000(colors[i].original.toLab(), colors[j].original.toLab()),
              greaterThanOrEqualTo(dedupeDeltaE),
            );
          }
        }
        expect(sum, lessThanOrEqualTo(1 + 1e-12));

        final file = File(_snapshotPath(name));
        final actual = _encode(r);
        if (_update) file.writeAsStringSync(actual);
        if (!file.existsSync()) {
          fail('Missing ${file.path}; run with UPDATE_SNAPSHOTS=1');
        }
        expect(actual, file.readAsStringSync());
      });

      test('count 12 runs in under 1 s', () {
        extract(bytes, ExtractionRequest(count: 3)); // Warm up the JIT.
        final sw = Stopwatch()..start();
        final r = extract(bytes, ExtractionRequest(count: 12));
        sw.stop();
        expect(r.colors, isNotEmpty);
        printOnFailure('$name: ${sw.elapsedMilliseconds} ms');
        expect(sw.elapsedMilliseconds, lessThan(1000));
      });

      test('carries no EXIF field except orientation', () {
        final decoded = img.decodeJpg(bytes)!;
        expect(decoded.iccProfile, isNull);
        for (final entry in decoded.exif.directories.entries) {
          expect(entry.value.sub.isEmpty, isTrue, reason: entry.key);
          expect(
            entry.value.keys.where((tag) => tag != 0x0112),
            isEmpty,
            reason: entry.key,
          );
          if (entry.key != 'ifd0') {
            expect(entry.value.isEmpty, isTrue, reason: entry.key);
          }
        }
      });

      test('is at most 512 px on the long side', () {
        final decoded = img.decodeJpg(bytes)!;
        expect(
          decoded.width > decoded.height ? decoded.width : decoded.height,
          lessThanOrEqualTo(512),
        );
      });
    });
  }
}
