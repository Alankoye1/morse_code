/// Builds WAV audio for Morse tones.
library;

import 'dart:math';
import 'dart:typed_data';

import '../data/morse.dart';

const int sampleRate = 44100;

const double _amplitude = 0.6;

/// Fade at each end of a tone, which removes clicks.
const int _rampSamples = sampleRate * 5 ~/ 1000;

/// A clip that plays [signals] with sample-accurate timing.
Uint8List buildClip(List<Signal> signals, Duration unit, int pitch) {
  final unitSamples = sampleRate * unit.inMicroseconds ~/ 1000000;
  final tail = sampleRate ~/ 20;
  final length =
      signals.fold(0, (sum, s) => sum + s.units * unitSamples) + tail;
  final samples = Int16List(length);

  var offset = 0;
  for (final signal in signals) {
    final count = signal.units * unitSamples;
    if (signal.on) {
      for (var i = 0; i < count; i++) {
        final edge = min(i, count - 1 - i);
        final envelope = edge >= _rampSamples
            ? 1.0
            : 0.5 - 0.5 * cos(pi * edge / _rampSamples);
        samples[offset + i] = _sample(i, pitch, envelope);
      }
    }
    offset += count;
  }
  return _wav(samples);
}

/// One second of steady tone. A whole number of cycles fits in a second, so it
/// loops without a seam.
Uint8List buildLoop(int pitch) {
  final samples = Int16List(sampleRate);
  for (var i = 0; i < sampleRate; i++) {
    samples[i] = _sample(i, pitch, 1);
  }
  return _wav(samples);
}

int _sample(int i, int pitch, double envelope) =>
    (sin(2 * pi * pitch * i / sampleRate) * _amplitude * envelope * 32767)
        .round();

/// Wraps 16-bit mono samples in a WAV container.
Uint8List _wav(Int16List samples) {
  const headerBytes = 44;
  final dataBytes = samples.length * 2;
  final bytes = Uint8List(headerBytes + dataBytes);
  final view = ByteData.sublistView(bytes);

  void tag(int offset, String text) =>
      bytes.setRange(offset, offset + text.length, text.codeUnits);

  tag(0, 'RIFF');
  view.setUint32(4, headerBytes - 8 + dataBytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little); // PCM
  view.setUint16(22, 1, Endian.little); // mono
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  view.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    view.setInt16(headerBytes + i * 2, samples[i], Endian.little);
  }
  return bytes;
}
