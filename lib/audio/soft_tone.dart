import 'dart:math' as math;
import 'dart:typed_data';

/// Kısa, alçak genlikli bir ton. Tepe ses tam skalanın çok altında kalır.
class SoftTone {
  static const sampleRate = 22050;

  static final Uint8List reveal = tone(frequency: 740, milliseconds: 42);
  static final Uint8List flag = tone(frequency: 210, milliseconds: 36);
  static final Uint8List levelOpen = tone(frequency: 494, milliseconds: 68);
  static final Uint8List levelClear = sequence(const [
    (frequency: 523, milliseconds: 70),
    (frequency: 659, milliseconds: 90),
  ]);

  static Uint8List tone({
    required double frequency,
    required int milliseconds,
    double volume = 0.2,
  }) {
    return _wav(_samples(frequency, milliseconds, volume));
  }

  static Uint8List sequence(
    List<({double frequency, int milliseconds})> notes, {
    double volume = 0.18,
  }) {
    final pcm = BytesBuilder();
    for (final note in notes) {
      pcm.add(_samples(note.frequency, note.milliseconds, volume));
    }
    return _wav(pcm.toBytes());
  }

  static Uint8List _samples(double frequency, int milliseconds, double volume) {
    final count = math.max(1, (sampleRate * milliseconds / 1000).round());
    final data = Uint8List(count * 2);
    final view = ByteData.sublistView(data);
    for (var i = 0; i < count; i++) {
      final t = i / sampleRate;
      final sample =
          math.sin(2 * math.pi * frequency * t) * _envelope(i, count) * volume;
      view.setInt16(i * 2, (sample * 32767).round(), Endian.little);
    }
    return data;
  }

  /// Kısa giriş, hızlı sönüş ve çıkış. Tıklama duyulmasın diye uçlar sıfırdır.
  static double _envelope(int index, int count) {
    const attack = 90;
    const release = 140;
    final fadeIn = (index / attack).clamp(0.0, 1.0);
    final fadeOut = ((count - 1 - index) / release).clamp(0.0, 1.0);
    final decay = math.exp(-3.1 * index / count);
    return fadeIn * fadeOut * decay;
  }

  static Uint8List _wav(Uint8List pcm) {
    final dataLength = pcm.length;
    final header = ByteData(44);
    void write(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        header.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    write(0, 'RIFF');
    header.setUint32(4, 36 + dataLength, Endian.little);
    write(8, 'WAVE');
    write(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * 2, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    write(36, 'data');
    header.setUint32(40, dataLength, Endian.little);

    final wav = Uint8List(44 + dataLength);
    wav.setRange(0, 44, header.buffer.asUint8List(0, 44));
    wav.setRange(44, wav.length, pcm);
    return wav;
  }
}
