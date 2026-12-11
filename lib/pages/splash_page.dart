import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/side.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/court_art.dart';
import 'code_entry_page.dart';

/// 1. 인트로: 법정 배경 위에 판사·원고·피고가 등장한다. 화면 어디든 터치하면 다음으로.
///
/// 배경은 화면을 채우되 법대 중심을 유지하고, 캐릭터와 글자는
/// 화면 높이에 맞춰 크기를 정해 작은 화면에서도 잘리거나 꽉 차 보이지 않게 한다.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  /// 숨 쉬듯 반복되는 모션 (판사 둥실, 문구 깜빡임).
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  /// 처음 한 번 캐릭터가 차례로 등장하는 모션.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  bool _leaving = false;

  @override
  void dispose() {
    _loop.dispose();
    _enter.dispose();
    super.dispose();
  }

  void _next() {
    if (_leaving) return;
    _leaving = true;
    // 브라우저는 사용자가 화면을 누른 뒤에만 소리를 허용하므로 여기서 BGM을 켠다.
    SoundService.instance.startBgm();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const CodeEntryPage()));
  }

  /// [start]~[end] 구간에서 0→1로 부드럽게 올라가는 등장 값.
  double _appear(double start, double end) => Curves.easeOutBack
      .transform(((_enter.value - start) / (end - start)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Scaffold(
      backgroundColor: tokens.plumDeep,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CourtArt(region: Art.roomPortrait),
            // 글자가 잘 보이도록 위·아래를 살짝 어둡게.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.plumDeep.withValues(alpha: 0.55),
                    Colors.transparent,
                    Colors.transparent,
                    tokens.plumDeep.withValues(alpha: 0.75),
                  ],
                  stops: const [0, 0.3, 0.55, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  // 캐릭터 카드 크기를 화면 높이·너비에 맞춘다.
                  final cardH = math.min(box.maxHeight * 0.22, 190.0);
                  final cardW = math.min(cardH * 0.8, (box.maxWidth - 80) / 3);
                  return AnimatedBuilder(
                    animation: Listenable.merge([_loop, _enter]),
                    builder: (context, _) {
                      final wave = math.sin(_loop.value * 2 * math.pi);
                      final blink = 0.55 + 0.45 * (wave + 1) / 2;
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.lg,
                              vertical: AppTokens.lg,
                            ),
                            child: Column(
                              children: [
                                _Logo(glow: (wave + 1) / 2),
                                const Spacer(),
                                // 판사: 가운데에서 천천히 둥실.
                                Opacity(
                                  opacity: _appear(0, 0.5).clamp(0.0, 1.0),
                                  child: Transform.translate(
                                    offset: Offset(0, -4 * wave),
                                    child: CharacterCard(
                                      art: const CourtArt.judge(),
                                      label: '판사',
                                      color: tokens.gold,
                                      width: cardW * 1.1,
                                      height: cardH,
                                    ),
                                  ),
                                ),
                                SizedBox(height: cardH * 0.12),
                                // 원고 VS 피고: 양옆에서 미끄러져 들어온다.
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _slideIn(
                                      from: -1,
                                      t: _appear(0.3, 0.8),
                                      child: CharacterCard(
                                        art: CourtArt.party(Side.a),
                                        label: Side.a.label,
                                        color: tokens.sideA,
                                        width: cardW,
                                        height: cardH * 0.9,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTokens.md,
                                      ),
                                      child: Text(
                                        'VS',
                                        style: text.headlineSmall?.copyWith(
                                          color: tokens.goldLight,
                                          shadows: const [
                                            Shadow(blurRadius: 8),
                                          ],
                                        ),
                                      ),
                                    ),
                                    _slideIn(
                                      from: 1,
                                      t: _appear(0.45, 1),
                                      child: CharacterCard(
                                        art: CourtArt.party(Side.b),
                                        label: Side.b.label,
                                        color: tokens.sideB,
                                        width: cardW,
                                        height: cardH * 0.9,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppTokens.lg),
                                Opacity(
                                  opacity: blink,
                                  child: Text(
                                    '화면을 터치해서 입장하세요',
                                    style: text.bodyLarge?.copyWith(
                                      color: tokens.ivory,
                                      fontWeight: FontWeight.w700,
                                      shadows: const [Shadow(blurRadius: 6)],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slideIn({
    required double from,
    required double t,
    required Widget child,
  }) {
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(from * 60 * (1 - t), 0),
        child: child,
      ),
    );
  }
}

/// 상단 로고 명판.
class _Logo extends StatelessWidget {
  const _Logo({required this.glow});

  final double glow;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.lg,
        vertical: AppTokens.md,
      ),
      decoration: BoxDecoration(
        color: tokens.plumDeep.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: tokens.gold, width: 2),
        boxShadow: [
          BoxShadow(
            color: tokens.goldLight.withValues(alpha: 0.35 * glow),
            blurRadius: 24 * glow,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.balance_rounded, color: tokens.gold, size: 30),
              const SizedBox(width: AppTokens.sm),
              Text(
                '재판한판',
                style: text.displaySmall?.copyWith(
                  color: tokens.ivory,
                  fontSize: 36,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '사소한 논쟁도, 이제는 재판으로!',
            style: text.titleMedium?.copyWith(color: tokens.goldLight),
          ),
        ],
      ),
    );
  }
}
