// Tổng hợp toàn bộ âm thanh của game thành file WAV (16-bit mono).
// Chạy lại khi muốn chỉnh âm thanh:
//   dart run tool/generate_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 22050;
final _rng = Random(7);

void main() {
  final dir = Directory('assets/sounds')..createSync(recursive: true);
  final sounds = <String, List<double>>{
    'pop': pop(),
    'correct': arpeggio(['C6', 'E6', 'G6'], 0.07, tail: 0.25),
    'combo': arpeggio(['C6', 'E6', 'G6', 'C7'], 0.06, tail: 0.3),
    'wrong': boing(),
    'miss': whistleDown(),
    'win': fanfare(),
    'lose': sadTrombone(),
    'click': click(),
    'music': music(),
  };
  sounds.forEach((name, samples) {
    final file = File('${dir.path}/$name.wav');
    file.writeAsBytesSync(toWav(samples));
    stdout.writeln(
        '${file.path}  ${(samples.length / sampleRate).toStringAsFixed(2)}s');
  });
}

// ───────────────────────── Công cụ ─────────────────────────

double noteFreq(String note) {
  const names = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
  final m = RegExp(r'^([A-G])(#?)(\d)$').firstMatch(note)!;
  final midi =
      12 * (int.parse(m[3]!) + 1) + names[m[1]]! + (m[2] == '#' ? 1 : 0);
  return 440 * pow(2, (midi - 69) / 12).toDouble();
}

List<double> silence(double seconds) =>
    List.filled((seconds * sampleRate).round(), 0.0);

/// Cộng [src] vào [dst] tại thời điểm [at] (giây).
void mixInto(List<double> dst, List<double> src, double at, [double gain = 1]) {
  final start = (at * sampleRate).round();
  for (var i = 0; i < src.length && start + i < dst.length; i++) {
    dst[start + i] += src[i] * gain;
  }
}

/// Một nốt nhạc có đường bao ADSR đơn giản.
/// [wave]: 'sine' | 'triangle' | 'soft' (sine + bồi âm nhẹ, giống chuông).
List<double> tone(
  double freq,
  double seconds, {
  String wave = 'sine',
  double attack = 0.005,
  double release = 0.08,
  double decayTo = 1.0,
  double freqEnd = 0,
}) {
  final n = (seconds * sampleRate).round();
  final out = List<double>.filled(n, 0);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final f = freqEnd > 0 ? freq + (freqEnd - freq) * (t / seconds) : freq;
    phase += 2 * pi * f / sampleRate;
    double v;
    switch (wave) {
      case 'triangle':
        final p = (phase / (2 * pi)) % 1.0;
        v = 4 * (p < 0.5 ? p : 1 - p) - 1;
      case 'soft':
        v = sin(phase) * 0.75 + sin(phase * 2) * 0.18 + sin(phase * 3) * 0.07;
      default:
        v = sin(phase);
    }
    double env;
    if (t < attack) {
      env = t / attack;
    } else {
      env = 1 - (1 - decayTo) * ((t - attack) / max(1e-6, seconds - attack));
    }
    final remain = seconds - t;
    if (remain < release) env *= remain / release;
    out[i] = v * env;
  }
  return out;
}

List<double> noise(double seconds, {double decay = 30}) {
  final n = (seconds * sampleRate).round();
  return List.generate(n, (i) {
    final t = i / sampleRate;
    return (_rng.nextDouble() * 2 - 1) * exp(-t * decay);
  });
}

List<double> normalize(List<double> s, [double peak = 0.85]) {
  final m = s.fold<double>(0, (a, b) => max(a, b.abs()));
  if (m == 0) return s;
  return s.map((v) => v / m * peak).toList();
}

Uint8List toWav(List<double> samples) {
  final dataLen = samples.length * 2;
  final b = ByteData(44 + dataLen);
  void str(int off, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  b.setUint32(4, 36 + dataLen, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  str(36, 'data');
  b.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    b.setInt16(44 + i * 2, v, Endian.little);
  }
  return b.buffer.asUint8List();
}

// ───────────────────────── Hiệu ứng ─────────────────────────

/// Tiếng "bụp" khi bóng nổ: tiếng ồn ngắn + âm trầm tụt nhanh.
List<double> pop() {
  final out = silence(0.18);
  mixInto(out, noise(0.12, decay: 45), 0, 0.9);
  mixInto(out, tone(520, 0.12, freqEnd: 120, release: 0.06), 0, 0.8);
  return normalize(out, 0.9);
}

List<double> arpeggio(List<String> notes, double step, {double tail = 0.2}) {
  final out = silence(step * notes.length + tail);
  for (var i = 0; i < notes.length; i++) {
    final isLast = i == notes.length - 1;
    mixInto(
      out,
      tone(noteFreq(notes[i]), isLast ? step + tail : step * 1.6,
          wave: 'soft', decayTo: 0.3, release: isLast ? 0.15 : 0.04),
      i * step,
      0.6,
    );
  }
  return normalize(out, 0.7);
}

/// Tiếng "boing" trầm, nhẹ nhàng — báo sai mà không làm bé sợ.
List<double> boing() {
  final n = (0.32 * sampleRate).round();
  var phase = 0.0;
  final out = List<double>.generate(n, (i) {
    final t = i / sampleRate;
    final f = 260 - 110 * (t / 0.32) + sin(t * 2 * pi * 14) * 18;
    phase += 2 * pi * f / sampleRate;
    final env = min(1.0, t / 0.01) * exp(-t * 6);
    return (sin(phase) * 0.8 + sin(phase * 2) * 0.2) * env;
  });
  return normalize(out, 0.6);
}

List<double> whistleDown() {
  final out = tone(900, 0.45, freqEnd: 300, wave: 'sine', release: 0.12);
  return normalize(out, 0.5);
}

List<double> fanfare() {
  final out = silence(1.5);
  const seq = [
    ('C5', 0.0, 0.13),
    ('E5', 0.13, 0.13),
    ('G5', 0.26, 0.13),
    ('C6', 0.39, 0.25),
    ('G5', 0.64, 0.12),
    ('C6', 0.76, 0.7),
  ];
  for (final (note, at, dur) in seq) {
    mixInto(
        out,
        tone(noteFreq(note), dur,
            wave: 'triangle', decayTo: 0.7, release: 0.06),
        at,
        0.5);
    mixInto(
        out,
        tone(noteFreq(note) * 2, dur,
            wave: 'sine', decayTo: 0.4, release: 0.06),
        at,
        0.15);
  }
  // Hợp âm nền cho nốt cuối
  for (final n in ['E5', 'G5']) {
    mixInto(
        out,
        tone(noteFreq(n), 0.7, wave: 'sine', decayTo: 0.5, release: 0.2),
        0.76,
        0.2);
  }
  return normalize(out, 0.8);
}

/// "Woa woa" hài hước, nhẹ nhàng khi hết tim.
List<double> sadTrombone() {
  final out = silence(1.5);
  const seq = [('G4', 0.0, 0.3), ('F#4', 0.3, 0.3), ('F4', 0.6, 0.3)];
  for (final (note, at, dur) in seq) {
    mixInto(
        out,
        tone(noteFreq(note), dur,
            wave: 'triangle', decayTo: 0.6, release: 0.05),
        at,
        0.5);
  }
  final n = (0.6 * sampleRate).round();
  var phase = 0.0;
  final last = List<double>.generate(n, (i) {
    final t = i / sampleRate;
    final f = noteFreq('E4') * (1 + sin(t * 2 * pi * 6) * 0.015);
    phase += 2 * pi * f / sampleRate;
    final p = (phase / (2 * pi)) % 1.0;
    final v = 4 * (p < 0.5 ? p : 1 - p) - 1;
    return v * min(1.0, t / 0.01) * (1 - t / 0.6);
  });
  mixInto(out, last, 0.9, 0.5);
  return normalize(out, 0.6);
}

List<double> click() {
  final out = silence(0.05);
  mixInto(out, tone(1400, 0.035, release: 0.02, decayTo: 0.2), 0, 0.7);
  mixInto(out, noise(0.02, decay: 200), 0, 0.2);
  return normalize(out, 0.5);
}

// ───────────────────────── Nhạc nền ─────────────────────────

/// Giai điệu vui tươi tự sáng tác, 8 ô nhịp, lặp lại liền mạch.
List<double> music() {
  const bpm = 132.0;
  const eighth = 60 / bpm / 2;
  const bar = eighth * 8;

  // Mỗi ô nhịp 8 móc đơn; '-' là nghỉ.
  const melody = [
    ['C5', 'E5', 'G5', 'E5', 'A5', 'G5', 'E5', '-'],
    ['D5', 'G5', 'B5', 'G5', 'A5', 'G5', 'D5', '-'],
    ['C5', 'E5', 'A5', 'E5', 'G5', 'E5', 'C5', '-'],
    ['A4', 'C5', 'F5', 'C5', 'E5', 'D5', 'C5', '-'],
    ['E5', 'E5', 'G5', '-', 'E5', 'E5', 'G5', '-'],
    ['D5', 'E5', 'D5', 'B4', 'G4', '-', 'G4', '-'],
    ['A4', 'C5', 'F5', 'A5', 'G5', 'F5', 'E5', 'D5'],
    ['C5', '-', 'G4', '-', 'C5', '-', '-', '-'],
  ];
  // (nốt gốc, nốt quãng 5) cho bè trầm của mỗi ô nhịp
  const bass = [
    ('C3', 'G3'),
    ('G2', 'D3'),
    ('A2', 'E3'),
    ('F2', 'C3'),
    ('C3', 'G3'),
    ('G2', 'D3'),
    ('F2', 'C3'),
    ('C3', 'G3'),
  ];

  final out = silence(bar * melody.length);
  for (var b = 0; b < melody.length; b++) {
    final barStart = b * bar;
    for (var i = 0; i < 8; i++) {
      final note = melody[b][i];
      if (note == '-') continue;
      mixInto(
        out,
        tone(noteFreq(note), eighth * 0.92,
            wave: 'triangle', decayTo: 0.55, release: 0.04),
        barStart + i * eighth,
        0.30,
      );
    }
    final (root, fifth) = bass[b];
    for (var beat = 0; beat < 4; beat++) {
      mixInto(
        out,
        tone(noteFreq(beat.isEven ? root : fifth), eighth * 1.8,
            wave: 'sine', decayTo: 0.4, release: 0.05),
        barStart + beat * eighth * 2,
        0.30,
      );
      // Tiếng "tách" nhẹ ở phách lẻ
      mixInto(out, noise(0.03, decay: 150),
          barStart + beat * eighth * 2 + eighth, 0.05);
    }
  }
  return normalize(out, 0.75);
}
