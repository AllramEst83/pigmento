import 'dart:typed_data';

const _signature = [137, 80, 78, 71, 13, 10, 26, 10];

/// The chunk types of the PNG [bytes], in file order. Throws [StateError]
/// when [bytes] is not a well-formed PNG.
List<String> pngChunkTypes(Uint8List bytes) {
  for (var i = 0; i < _signature.length; i++) {
    if (bytes.length <= i || bytes[i] != _signature[i]) {
      throw StateError('Not a PNG');
    }
  }
  final data = ByteData.sublistView(bytes);
  final types = <String>[];
  var offset = 8;
  while (offset + 8 <= bytes.length) {
    final length = data.getUint32(offset);
    final type = String.fromCharCodes(bytes.sublist(offset + 4, offset + 8));
    types.add(type);
    offset += 12 + length;
    if (type == 'IEND') break;
  }
  if (types.isEmpty || types.last != 'IEND' || offset != bytes.length) {
    throw StateError('Truncated or trailing data');
  }
  return types;
}

/// Chunk types that carry metadata: EXIF, text and time.
const metadataChunkTypes = {'eXIf', 'tEXt', 'zTXt', 'iTXt', 'tIME'};
