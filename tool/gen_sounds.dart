// 재판한판 효과음·BGM 합성기.
//
// 외부 음원을 쓰지 않고 사인파·잡음을 직접 합성해 WAV를 만든다. (저작권 걱정 없는 원본 소리)
// 실행: dart run tool/gen_sounds.dart  →  assets/sounds/*.wav
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int sampleRate = 22050;
final math.Random rng = math.Random(20261211);

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  write('tick', tick());
  write('gavel', gavel());
  write('babble', babble());
  write('suspense', suspense());
  write('bgm', bgm());
}

// ---------------------------------------------------------------- 공통

Float64List buffer(double seconds) =>
    Float64List((seconds * sampleRate).round());

double env(double t, double attack, double decay) {
  if (t < 0) return 0;
  if (t < attack) return t / attack;
  return math.exp(-(t - attack) / decay);
}

void write(String name, Float64List samples) {
  var peak = 0.0;
  for (final s in samples) {
    peak = math.max(peak, s.abs());
  }
  final gain = peak == 0 ? 1.0 : 0.89 / peak;
  final data = ByteData(44 + samples.length * 2);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i] * gain).clamp(-1.0, 1.0);
    data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  File('assets/sounds/$name.wav').writeAsBytesSync(data.buffer.asUint8List());
  stdout.writeln(
    'assets/sounds/$name.wav  ${(samples.length / sampleRate).toStringAsFixed(2)}s',
  );
}

// ---------------------------------------------------------------- 시계 째깍

Float64List tick() {
  final out = buffer(0.09);
  for (var i = 0; i < out.length; i++) {
    final t = i / sampleRate;
    final e = env(t, 0.001, 0.012);
    out[i] = e *
        (0.6 * math.sin(2 * math.pi * 2400 * t) +
            0.3 * math.sin(2 * math.pi * 3700 * t) +
            0.25 * (rng.nextDouble() * 2 - 1));
  }
  return out;
}

// ---------------------------------------------------------------- 망치 "탕"

Float64List gavel() {
  final out = buffer(0.5);
  var noiseLp = 0.0;
  for (var i = 0; i < out.length; i++) {
    final t = i / sampleRate;
    // 묵직한 바닥 울림: 140Hz → 70Hz로 떨어지는 사인
    final f = 70 + 70 * math.exp(-t / 0.03);
    final thump = math.sin(2 * math.pi * f * t) * env(t, 0.002, 0.09);
    // 나무 두드리는 소리: 어긋난 배음 몇 개
    final wood = (math.sin(2 * math.pi * 610 * t) +
            0.7 * math.sin(2 * math.pi * 1180 * t) +
            0.5 * math.sin(2 * math.pi * 1730 * t)) *
        env(t, 0.001, 0.035);
    // 부딪히는 순간의 잡음
    noiseLp += 0.35 * ((rng.nextDouble() * 2 - 1) - noiseLp);
    final crack = noiseLp * env(t, 0.0005, 0.012);
    out[i] = 1.0 * thump + 0.45 * wood + 0.8 * crack;
  }
  return out;
}

// ---------------------------------------------------------------- 동물 옹알이

/// 짧은 음절을 무작위 음높이로 이어 붙인 웅얼거림. 모음 느낌은 배음 비율로 낸다.
Float64List babble() {
  const syllables = 9;
  const syllableLen = 0.075;
  const gap = 0.018;
  final out = buffer(syllables * (syllableLen + gap) + 0.1);
  // 귀여운 높은 음역의 5음 음계 (Hz)
  const scale = [523.3, 587.3, 659.3, 784.0, 880.0, 1046.5];
  // 모음별 배음 세기: 아·에·이·오·우 비슷한 색
  const vowels = [
    [1.0, 0.8, 0.5, 0.25, 0.1],
    [1.0, 0.5, 0.7, 0.4, 0.2],
    [1.0, 0.3, 0.2, 0.6, 0.4],
    [1.0, 0.9, 0.3, 0.1, 0.05],
    [1.0, 0.4, 0.1, 0.05, 0.02],
  ];
  var phase = 0.0;
  for (var s = 0; s < syllables; s++) {
    final start = s * (syllableLen + gap);
    final f0 = scale[rng.nextInt(scale.length)];
    final glide = (rng.nextDouble() - 0.4) * 0.25; // 음절 안에서 살짝 오르내림
    final vowel = vowels[rng.nextInt(vowels.length)];
    final len = syllableLen * (0.8 + rng.nextDouble() * 0.4);
    final n = (len * sampleRate).round();
    final offset = (start * sampleRate).round();
    for (var i = 0; i < n && offset + i < out.length; i++) {
      final u = i / n;
      final f = f0 * (1 + glide * u);
      phase += 2 * math.pi * f / sampleRate;
      var v = 0.0;
      for (var h = 0; h < vowel.length; h++) {
        v += vowel[h] * math.sin(phase * (h + 1));
      }
      // 입 모양처럼 빨리 열고 천천히 닫기
      final e = u < 0.15 ? u / 0.15 : math.pow(1 - (u - 0.15) / 0.85, 1.5);
      out[offset + i] += v * e;
    }
  }
  return out;
}

// ---------------------------------------------------------------- 판결 기다리는 긴장감 (반복 재생)

/// 2.4초마다 이어지는 작은 스네어 롤 + 낮은 지속음 + 두근 소리.
Float64List suspense() {
  const seconds = 2.4; // 정수 박자 단위라 끊김 없이 반복된다.
  final out = buffer(seconds);
  // 지속음: 2.4초 안에 정수 번 도는 주파수만 쓴다. (반복 경계에서 튀지 않게)
  double loopFreq(double f) => (f * seconds).roundToDouble() / seconds;
  final padA = loopFreq(110.0);
  final padE = loopFreq(164.8);
  final padTrem = 1 / seconds * 2;
  var lp = 0.0;
  for (var i = 0; i < out.length; i++) {
    final t = i / sampleRate;
    final pad = (math.sin(2 * math.pi * padA * t) +
            0.6 * math.sin(2 * math.pi * padE * t)) *
        (0.75 + 0.25 * math.sin(2 * math.pi * padTrem * t));
    // 스네어 롤: 초당 16번, 박마다 살짝 세게
    const hitRate = 16.0;
    final hitT = t % (1 / hitRate);
    final hitIndex = (t * hitRate).floor();
    final accent = hitIndex % 4 == 0 ? 1.0 : 0.6;
    lp += 0.5 * ((rng.nextDouble() * 2 - 1) - lp);
    final snare = lp * env(hitT, 0.001, 0.018) * accent;
    // 두근: 1.2초마다 쿵-쿵
    final beatT = t % 1.2;
    double heart(double at) {
      final x = beatT - at;
      return math.sin(2 * math.pi * 55 * x) * env(x, 0.004, 0.07);
    }

    out[i] = 0.35 * pad + 0.45 * snare + 0.9 * (heart(0) + 0.7 * heart(0.22));
  }
  return out;
}

// ---------------------------------------------------------------- BGM (반복 재생)

/// 차분하고 밝은 법정 분위기: 오르간 같은 화음 + 베이스 + 종소리 선율.
/// 100 BPM, 4/4박자, 8마디 = 약 19초. 마지막 화음(G)이 처음(C)으로 자연스럽게 돌아간다.
Float64List bgm() {
  const bpm = 100.0;
  const beat = 60 / bpm;
  const bar = beat * 4;
  const bars = 8;
  final out = buffer(bar * bars);

  double midi(num note) => 440.0 * math.pow(2, (note - 69) / 12);

  // 화음 진행 (근음 MIDI, 구성음)
  const chords = [
    [48, 60, 64, 67], // C
    [45, 57, 60, 64], // Am
    [41, 57, 60, 65], // F
    [43, 55, 59, 62], // G
    [48, 60, 64, 67], // C
    [40, 55, 59, 64], // Em
    [41, 57, 60, 65], // F
    [43, 55, 62, 65], // G7
  ];

  // 오르간 화음과 베이스
  for (var b = 0; b < bars; b++) {
    final start = b * bar;
    final chord = chords[b];
    final n0 = (start * sampleRate).round();
    final n = (bar * sampleRate).round();
    for (var i = 0; i < n && n0 + i < out.length; i++) {
      final t = i / sampleRate;
      final abs = (n0 + i) / sampleRate;
      // 마디 경계에서 부드럽게 겹치도록 천천히 올리고 내린다.
      final fade = math.min(1.0, math.min(t / 0.35, (bar - t) / 0.35));
      var organ = 0.0;
      for (final note in chord.sublist(1)) {
        final f = midi(note);
        organ += math.sin(2 * math.pi * f * abs) +
            0.35 * math.sin(2 * math.pi * f * 2 * abs) +
            0.12 * math.sin(2 * math.pi * f * 3 * abs);
      }
      // 아주 느린 떨림(코러스 느낌)
      organ *= 0.9 + 0.1 * math.sin(2 * math.pi * 0.5 * abs);
      // 베이스: 박의 1, 3번째에 짚는다.
      final beatInBar = t % (beat * 2);
      final bassF = midi(chord[0]);
      final bass = (math.sin(2 * math.pi * bassF * abs) +
              0.3 * math.sin(2 * math.pi * bassF * 2 * abs)) *
          env(beatInBar, 0.02, 0.55);
      out[n0 + i] += 0.11 * organ * fade + 0.32 * bass * fade;
    }
  }

  // 종소리 선율 (박 단위 위치, MIDI 음, 길이)
  const melody = [
    [0, 72, 1], [1, 76, 1], [2, 79, 2], //
    [4, 76, 1], [5, 72, 1], [6, 76, 2], //
    [8, 77, 1], [9, 76, 1], [10, 74, 1], [11, 72, 1], //
    [12, 74, 3], [15, 71, 1], //
    [16, 72, 1], [17, 76, 1], [18, 79, 1.5], [19.5, 81, 0.5], //
    [20, 79, 2], [22, 76, 2], //
    [24, 77, 1], [25, 81, 1], [26, 79, 1], [27, 77, 1], //
    [28, 74, 2], [30, 71, 1], [31, 74, 1],
  ];
  for (final m in melody) {
    final start = (m[0] * beat * sampleRate).round();
    final f = midi(m[1]);
    final len = math.min(m[2] * beat + 0.9, 2.4);
    final n = (len * sampleRate).round();
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      // 반복 재생 경계를 넘는 꼬리는 처음으로 감는다.
      final idx = (start + i) % out.length;
      final bell = math.sin(2 * math.pi * f * t) +
          0.3 * math.sin(2 * math.pi * f * 2.0 * t) * math.exp(-t / 0.3) +
          0.15 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t / 0.15);
      out[idx] += 0.2 * bell * env(t, 0.004, 0.7);
    }
  }
  return out;
}
