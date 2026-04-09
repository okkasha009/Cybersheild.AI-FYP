import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const String _transparentImageBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO7+X2QAAAAASUVORK5CYII=';

Future<void> mockAssetImages() async {
  final bytes = base64Decode(_transparentImageBase64);
  final pngData = ByteData.view(Uint8List.fromList(bytes).buffer);
  const codec = StringCodec();
  const standardCodec = StandardMessageCodec();
  final manifestData = standardCodec.encodeMessage(<String, dynamic>{
    'assets/Logos/logo.png': <Map<String, dynamic>>[
      <String, dynamic>{'asset': 'assets/Logos/logo.png'},
    ],
  });

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final key = codec.decodeMessage(message);
        if (key == 'AssetManifest.bin') {
          return manifestData;
        }
        if (key != null && key.endsWith('assets/Logos/logo.png')) {
          return pngData;
        }
        return null;
      });
}
