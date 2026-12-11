import 'package:flutter/material.dart';

import '../services/sound_service.dart';

/// 소리 켜기/끄기 버튼. 어느 화면에 두어도 같은 음소거 상태를 쓴다.
class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final sound = SoundService.instance;
    return ListenableBuilder(
      listenable: sound,
      builder: (context, _) => IconButton(
        tooltip: sound.muted ? '소리 켜기' : '소리 끄기',
        color: color,
        icon: Icon(
          sound.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
        ),
        onPressed: sound.toggleMute,
      ),
    );
  }
}
