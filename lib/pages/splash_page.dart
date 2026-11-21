import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/courtroom_scene.dart';
import '../widgets/judge_mascot.dart';
import 'code_entry_page.dart';

/// 1. 인트로: 재판장 마스코트와 반짝이는 문장. 화면 어디든 터치하면 다음으로.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  bool _leaving = false;

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _next() {
    if (_leaving) return;
    _leaving = true;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const CodeEntryPage()));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final t = _motion.value;
            final wave = math.sin(t * 2 * math.pi);
            // 문장 반짝임: 한 주기 앞쪽 절반에서만 번쩍
            final sparkle = t < 0.5 ? math.sin(t * 2 * math.pi) : 0.0;
            // 깜빡임: 주기 끝 무렵 잠깐
            final blink = t > 0.92
                ? math.sin((t - 0.92) / 0.08 * math.pi)
                : 0.0;
            return Stack(
              fit: StackFit.expand,
              children: [
                CourtroomScene(
                  sparkle: sparkle,
                  judge: Transform.translate(
                    offset: Offset(0, wave * 4),
                    child: JudgeMascot(
                      gavelAngle: -0.35 + wave * 0.12,
                      blink: blink,
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      const Spacer(flex: 9),
                      Text(
                        '재판한판',
                        style: text.displaySmall?.copyWith(
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: tokens.woodDark,
                              blurRadius: 0,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTokens.xs),
                      Text(
                        '사소한 논쟁도, 이제는 재판으로!',
                        style: text.titleMedium?.copyWith(
                          color: tokens.goldLight,
                        ),
                      ),
                      const Spacer(),
                      Opacity(
                        opacity: 0.55 + 0.45 * wave.abs(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.md,
                            vertical: AppTokens.sm,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.ivory,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '화면을 터치해서 입장하세요',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.xl),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
