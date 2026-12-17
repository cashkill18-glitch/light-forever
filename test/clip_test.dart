import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('blackout clip is a decodable 30 fps animation, audio is bundled', () async {
    final data = await rootBundle.load('assets/blackout/clip.webp');
    expect(data.lengthInBytes, lessThan(1024 * 1024));
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: 184, targetHeight: 184);
    expect(codec.frameCount, greaterThan(200));
    final f = await codec.getNextFrame();
    expect(f.image.width, greaterThan(0));
    expect(f.duration.inMilliseconds, inInclusiveRange(30, 40));
    final audio = await rootBundle.load('assets/blackout/voice.mp3');
    expect(audio.lengthInBytes, greaterThan(50 * 1024));
  });
}
