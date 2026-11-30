import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/features/extract/extract_store.dart';

void main() {
  late Directory root;
  late FileExtractStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('extract_store_test');
    store = FileExtractStore(directory: () async => root);
  });
  tearDown(() => root.deleteSync(recursive: true));

  File file(String name) => File('${root.path}/extract/$name');

  test('save then load round-trips', () async {
    final photo = Uint8List.fromList([1, 2, 3, 4]);
    await store.savePhoto(photo);
    await store.saveSettings({'count': 6, 'photoId': photoIdOf(photo)});
    final loaded = (await store.load())!;
    expect(loaded.photo, photo);
    expect(loaded.settings, {'count': 6, 'photoId': photoIdOf(photo)});
  });

  test('missing files or non-map JSON give null', () async {
    expect(await store.load(), isNull);
    await store.savePhoto(Uint8List.fromList([1]));
    expect(await store.load(), isNull); // no settings yet

    await store.saveSettings({'count': 6});
    file(FileExtractStore.settingsName).writeAsStringSync('[1, 2]');
    expect(await store.load(), isNull);
    file(FileExtractStore.settingsName).writeAsStringSync('{not json');
    expect(await store.load(), isNull);
  });

  test('no temporary file is left after writes', () async {
    await store.savePhoto(Uint8List.fromList([9, 9]));
    await store.saveSettings({'count': 3});
    final names = [
      for (final f in Directory('${root.path}/extract').listSync())
        f.uri.pathSegments.last,
    ];
    expect(names.where((n) => n.endsWith('.tmp')), isEmpty);
    expect(
      names,
      unorderedEquals([
        FileExtractStore.photoName,
        FileExtractStore.settingsName,
      ]),
    );
  });

  test('concurrent saves end with the last value', () async {
    await store.savePhoto(Uint8List.fromList([1]));
    await Future.wait([
      for (var i = 0; i < 20; i++) store.saveSettings({'count': i}),
    ]);
    expect((await store.load())!.settings, {'count': 19});
  });

  test('photoIdOf depends on the bytes', () {
    expect(
      photoIdOf(Uint8List.fromList([1, 2])),
      photoIdOf(Uint8List.fromList([1, 2])),
    );
    expect(
      photoIdOf(Uint8List.fromList([1, 2])),
      isNot(photoIdOf(Uint8List.fromList([2, 1]))),
    );
  });
}
