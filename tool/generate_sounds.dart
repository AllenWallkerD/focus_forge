// ignore_for_file: avoid_print
// Generates 8-bit game sound WAV files for FocusForge.
// Run: dart run tool/generate_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int sampleRate = 22050;
const int bitsPerSample = 16;
const int numChannels = 1;

/// Write a PCM WAV file from float samples [-1, 1].
void writeWav(String path, List<double> samples) {
  final dataSize = samples.length * 2; // 16-bit = 2 bytes per sample
  final fileSize = 44 + dataSize;

  final buffer = ByteData(fileSize);
  int offset = 0;

  void writeString(String s) {
    for (int i = 0; i < s.length; i++) {
      buffer.setUint8(offset++, s.codeUnitAt(i));
    }
  }

  void writeUint32(int v) {
    buffer.setUint32(offset, v, Endian.little);
    offset += 4;
  }

  void writeUint16(int v) {
    buffer.setUint16(offset, v, Endian.little);
    offset += 2;
  }

  // RIFF header
  writeString('RIFF');
  writeUint32(fileSize - 8);
  writeString('WAVE');

  // fmt chunk
  writeString('fmt ');
  writeUint32(16); // chunk size
  writeUint16(1); // PCM
  writeUint16(numChannels);
  writeUint32(sampleRate);
  writeUint32(sampleRate * numChannels * bitsPerSample ~/ 8); // byte rate
  writeUint16(numChannels * bitsPerSample ~/ 8); // block align
  writeUint16(bitsPerSample);

  // data chunk
  writeString('data');
  writeUint32(dataSize);

  for (final s in samples) {
    final clamped = s.clamp(-1.0, 1.0);
    final intVal = (clamped * 32767).round();
    buffer.setInt16(offset, intVal, Endian.little);
    offset += 2;
  }

  File(path).writeAsBytesSync(buffer.buffer.asUint8List());
}

/// Square wave oscillator.
double square(double freq, int sampleIndex) {
  final period = sampleRate / freq;
  return (sampleIndex % period) < (period / 2) ? 0.8 : -0.8;
}

/// Sine wave oscillator.
double sine(double freq, int sampleIndex) {
  return sin(2 * pi * freq * sampleIndex / sampleRate) * 0.8;
}

/// Linear envelope decay.
double decay(int sampleIndex, int totalSamples) {
  return 1.0 - (sampleIndex / totalSamples);
}

/// Generate a tone for given duration in ms.
List<double> tone(
  double Function(double freq, int i) osc,
  double freq,
  int durationMs, {
  bool applyDecay = false,
}) {
  final numSamples = (sampleRate * durationMs / 1000).round();
  return List.generate(numSamples, (i) {
    final sample = osc(freq, i);
    return applyDecay ? sample * decay(i, numSamples) : sample;
  });
}

/// Generate silence for given duration in ms.
List<double> silence(int durationMs) {
  final numSamples = (sampleRate * durationMs / 1000).round();
  return List.filled(numSamples, 0.0);
}

/// Noise burst with sine blend.
List<double> noisePlusSine(double freq, int durationMs) {
  final rng = Random(42);
  final numSamples = (sampleRate * durationMs / 1000).round();
  return List.generate(numSamples, (i) {
    final env = decay(i, numSamples);
    final noise = (rng.nextDouble() * 2 - 1) * 0.3;
    final s = sine(freq, i);
    return (noise + s) * env;
  });
}

/// Frequency sweep (linear).
List<double> sweep(double startFreq, double endFreq, int durationMs) {
  final numSamples = (sampleRate * durationMs / 1000).round();
  return List.generate(numSamples, (i) {
    final t = i / numSamples;
    final freq = startFreq + (endFreq - startFreq) * t;
    return sine(freq, i) * decay(i, numSamples);
  });
}

void main() {
  final outDir = 'assets/sounds';

  // 1. button_tap.wav — 30ms square click at 800Hz
  writeWav('$outDir/button_tap.wav', tone(square, 800, 30, applyDecay: true));
  print('  button_tap.wav');

  // 2. timer_tick.wav — 50ms sine tick at 1000Hz with decay
  writeWav('$outDir/timer_tick.wav', tone(sine, 1000, 50, applyDecay: true));
  print('  timer_tick.wav');

  // 3. timer_complete.wav — arpeggio C5-E5-G5-C6 (square, 150ms/note)
  writeWav('$outDir/timer_complete.wav', [
    ...tone(square, 523.25, 150, applyDecay: true), // C5
    ...silence(20),
    ...tone(square, 659.25, 150, applyDecay: true), // E5
    ...silence(20),
    ...tone(square, 783.99, 150, applyDecay: true), // G5
    ...silence(20),
    ...tone(square, 1046.50, 250, applyDecay: true), // C6 (longer)
  ]);
  print('  timer_complete.wav');

  // 4. break_start.wav — descending G5→E5 (square, 200ms/note)
  writeWav('$outDir/break_start.wav', [
    ...tone(square, 783.99, 200, applyDecay: true), // G5
    ...silence(30),
    ...tone(square, 659.25, 200, applyDecay: true), // E5
  ]);
  print('  break_start.wav');

  // 5. break_end.wav — ascending E5→G5 (square, 150ms/note)
  writeWav('$outDir/break_end.wav', [
    ...tone(square, 659.25, 150, applyDecay: true), // E5
    ...silence(20),
    ...tone(square, 783.99, 200, applyDecay: true), // G5
  ]);
  print('  break_end.wav');

  // 6. building_placed.wav — pop: noise+sine 400Hz, 100ms
  writeWav('$outDir/building_placed.wav', noisePlusSine(400, 100));
  print('  building_placed.wav');

  // 7. level_up.wav — fanfare C5-E5-G5-C6 (square, 250ms/note)
  writeWav('$outDir/level_up.wav', [
    ...tone(square, 523.25, 250, applyDecay: true),
    ...silence(30),
    ...tone(square, 659.25, 250, applyDecay: true),
    ...silence(30),
    ...tone(square, 783.99, 250, applyDecay: true),
    ...silence(30),
    ...tone(square, 1046.50, 400, applyDecay: true),
  ]);
  print('  level_up.wav');

  // 8. xp_earned.wav — coin chirp 800→1600Hz sine sweep, 80ms
  writeWav('$outDir/xp_earned.wav', sweep(800, 1600, 80));
  print('  xp_earned.wav');

  // 9. streak_milestone.wav — jingle G4-B4-D5-G5 (square, 200ms/note)
  writeWav('$outDir/streak_milestone.wav', [
    ...tone(square, 392.00, 200, applyDecay: true), // G4
    ...silence(25),
    ...tone(square, 493.88, 200, applyDecay: true), // B4
    ...silence(25),
    ...tone(square, 587.33, 200, applyDecay: true), // D5
    ...silence(25),
    ...tone(square, 783.99, 350, applyDecay: true), // G5
  ]);
  print('  streak_milestone.wav');

  print('Done! 9 WAV files generated in $outDir/');
}
