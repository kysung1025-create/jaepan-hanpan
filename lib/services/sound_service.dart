import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// 앱 전체의 BGM·효과음. 소리 파일은 tool/gen_sounds.dart로 만든 assets/sounds/*.wav.
///
/// - 소리 재생 실패는 앱 진행을 막지 않도록 모두 조용히 무시한다.
/// - 브라우저는 사용자가 화면을 한 번 눌러야 소리를 허용하므로 BGM은 인트로 터치에서 시작한다.
/// - 음소거 상태는 [muted]로 바꾸고, 바뀌면 리스너에게 알린다.
class SoundService extends ChangeNotifier {
  SoundService._();

  static final SoundService instance = SoundService._();

  static const _bgmVolume = 0.35;
  static const _duckedBgmVolume = 0.12;

  /// 위젯 테스트에서는 오디오 플러그인이 없으므로 아무것도 하지 않는다.
  static final bool _disabled =
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  AudioPlayer? _bgm;
  AudioPlayer? _suspense;
  final List<AudioPlayer> _sfxPool = [];
  int _nextSfx = 0;

  bool _muted = false;
  bool get muted => _muted;

  bool _bgmWanted = false;
  bool _ducked = false;

  void toggleMute() {
    _muted = !_muted;
    notifyListeners();
    if (_muted) {
      _safe(() => _bgm?.pause());
      _safe(() => _suspense?.pause());
    } else {
      if (_bgmWanted) startBgm();
    }
  }

  /// 법정 BGM을 반복 재생한다. 이미 재생 중이면 그대로 둔다.
  void startBgm() {
    _bgmWanted = true;
    if (_disabled || _muted) return;
    _safe(() async {
      final player = _bgm ??= AudioPlayer()..setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_ducked ? _duckedBgmVolume : _bgmVolume);
      if (player.state == PlayerState.playing) return;
      if (player.state == PlayerState.paused) {
        await player.resume();
      } else {
        await player.play(AssetSource('sounds/bgm.wav'));
      }
    });
  }

  /// 판결을 기다리는 동안 긴장감 소리를 반복하고 BGM은 작게 줄인다.
  void startSuspense() {
    _ducked = true;
    if (_disabled || _muted) return;
    _safe(() => _bgm?.setVolume(_duckedBgmVolume));
    _safe(() async {
      final player = _suspense ??= AudioPlayer()
        ..setReleaseMode(ReleaseMode.loop);
      if (player.state == PlayerState.playing) return;
      await player.setVolume(0.6);
      await player.play(AssetSource('sounds/suspense.wav'));
    });
  }

  void stopSuspense() {
    _ducked = false;
    if (_disabled) return;
    _safe(() => _suspense?.stop());
    if (!_muted) _safe(() => _bgm?.setVolume(_bgmVolume));
  }

  /// 남은 시간이 얼마 없을 때 1초마다 째깍.
  void tick() => _sfx('tick', 0.7);

  /// 판결 망치 "탕". 결과 화면에서 내려칠 때마다 한 번씩.
  void gavel() => _sfx('gavel', 1.0);

  /// 내 변론을 보냈을 때 동물 옹알이.
  void babble() => _sfx('babble', 0.8);

  void _sfx(String name, double volume) {
    if (_disabled || _muted) return;
    _safe(() async {
      // 짧은 소리가 겹쳐도 끊기지 않게 플레이어 몇 개를 돌려 쓴다.
      if (_sfxPool.length < 4) {
        _sfxPool.add(AudioPlayer()..setReleaseMode(ReleaseMode.stop));
      }
      final player = _sfxPool[_nextSfx % _sfxPool.length];
      _nextSfx++;
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource('sounds/$name.wav'));
    });
  }

  void _safe(FutureOr<void> Function() action) {
    try {
      final result = action();
      if (result is Future<void>) {
        result.catchError((Object error) {
          debugPrint('[SoundService] $error');
        });
      }
    } catch (error) {
      debugPrint('[SoundService] $error');
    }
  }
}
