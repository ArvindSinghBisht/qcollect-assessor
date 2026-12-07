import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/models.dart';

void main() {
  test('LocalMedia persists preview bytes as base64 for draft resume', () {
    final bytes = Uint8List.fromList(List<int>.generate(64, (i) => i));
    final media = LocalMedia(
      fieldId: 'site_photo',
      path: '',
      fileName: 'geotagged-photo.jpg',
      mimeType: 'image/jpeg',
      sizeBytes: bytes.length,
      bytes: bytes,
      latitude: 12.97,
      longitude: 77.59,
    );

    final json = media.toJson();
    expect(json['bytesBase64'], base64Encode(bytes));

    final restored = LocalMedia.fromJson(json);
    expect(restored.bytes, isNotNull);
    expect(restored.bytes, bytes);
    expect(restored.fileName, 'geotagged-photo.jpg');
  });

  test('LocalMedia omits oversized preview payloads from JSON', () {
    final bytes = Uint8List(1600 * 1024);
    final media = LocalMedia(
      fieldId: 'site_photo',
      path: '',
      fileName: 'huge.jpg',
      mimeType: 'image/jpeg',
      sizeBytes: bytes.length,
      bytes: bytes,
    );

    final json = media.toJson();
    expect(json.containsKey('bytesBase64'), isFalse);
  });
}
