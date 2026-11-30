import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/audio/soft_tone.dart';

void main() {
  test('tonlar kısa ve alçak genliklidir', () {
    for (final wav in [
      SoftTone.reveal,
      SoftTone.flag,
      SoftTone.levelOpen,
      SoftTone.levelClear,
    ]) {
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(_peak(wav), inInclusiveRange(400, 9000));
      expect(_milliseconds(wav), lessThan(220));
    }
  });
}

int _peak(Uint8List wav) {
  var peak = 0;
  for (var i = 44; i + 1 < wav.length; i += 2) {
    final unsigned = wav[i] | (wav[i + 1] << 8);
    final sample = unsigned > 32767 ? unsigned - 65536 : unsigned;
    final abs = sample.abs();
    if (abs > peak) peak = abs;
  }
  return peak;
}

int _milliseconds(Uint8List wav) {
  final samples = (wav.length - 44) ~/ 2;
  return (samples * 1000 / SoftTone.sampleRate).round();
}
