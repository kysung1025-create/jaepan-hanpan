import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/court_art.dart';
import 'code_entry_page.dart';

/// 1. 인트로: 법정 일러스트 위에 로고와 A·B 대결 구도. 화면 어디든 터치하면 다음으로.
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
    final panel = tokens.ink.withValues(alpha: 0.9);
    return Scaffold(
      backgroundColor: tokens.ink,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final wave = math.sin(_motion.value * 2 * math.pi);
            final glow = (wave + 1) / 2; // 0~1
            return Stack(
              fit: StackFit.expand,
              children: [
                // 아주 천천히 숨 쉬듯 확대되는 법정 일러스트
                Transform.scale(
                  scale: 1.02 + 0.02 * wave,
                  child: const CourtArt(region: CourtArt.portrait),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      // 로고 명판
                      Container(
                        margin: const EdgeInsets.fromLTRB(
                          AppTokens.lg,
                          AppTokens.lg,
                          AppTokens.lg,
                          0,
                        ),
                        padding: const EdgeInsets.fromLTRB(
                          AppTokens.lg,
                          AppTokens.md,
                          AppTokens.lg,
                          AppTokens.lg,
                        ),
                        decoration: BoxDecoration(
                          color: panel,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: tokens.gold, width: 2),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tokens.gold,
                                boxShadow: [
                                  BoxShadow(
                                    color: tokens.goldLight.withValues(
                                      alpha: 0.6 * glow,
                                    ),
                                    blurRadius: 24 * glow,
                                    spreadRadius: 4 * glow,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.balance_rounded,
                                color: tokens.ink,
                              ),
                            ),
                            const SizedBox(height: AppTokens.sm),
                            Text(
                              '재판한판',
                              style: text.displaySmall?.copyWith(
                                color: tokens.ivory,
                              ),
                            ),
                            const SizedBox(height: AppTokens.xs),
                            Text(
                              '사소한 논쟁도, 이제는 재판으로!',
                              style: text.titleMedium?.copyWith(
                                color: tokens.goldLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
                // 하단 대결 패널
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: panel,
                      border: Border(
                        top: BorderSide(color: tokens.gold, width: 2),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppTokens.lg,
                          AppTokens.lg,
                          AppTokens.lg,
                          AppTokens.xl,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CourtAvatar(
                                  region: CourtArt.rabbitFace,
                                  size: 80,
                                  borderColor: tokens.sideA,
                                  semanticLabel: 'A측 토끼',
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTokens.lg,
                                  ),
                                  child: Text(
                                    'VS',
                                    style: text.headlineSmall?.copyWith(
                                      color: tokens.goldLight,
                                    ),
                                  ),
                                ),
                                CourtAvatar(
                                  region: CourtArt.bearFace,
                                  size: 80,
                                  borderColor: tokens.sideB,
                                  semanticLabel: 'B측 곰',
                                ),
                              ],
                            ),
                            const SizedBox(height: AppTokens.md),
                            Opacity(
                              opacity: 0.55 + 0.45 * glow,
                              child: Text(
                                '화면을 터치해서 입장하세요',
                                style: text.bodyLarge?.copyWith(
                                  color: tokens.ivory,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
