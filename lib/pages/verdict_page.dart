import 'package:flutter/material.dart';

import '../models/room_session.dart';
import '../models/side.dart';
import '../models/verdict.dart';
import '../theme/app_theme.dart';
import '../widgets/courtroom_scene.dart';
import '../widgets/disclaimer.dart';
import '../widgets/judge_mascot.dart';
import 'code_entry_page.dart';

/// 5. 결과: 마스코트가 망치를 치고, 금색 판결 카드에 결과와 이유를 보여준다.
class VerdictPage extends StatefulWidget {
  const VerdictPage({super.key, required this.session, required this.verdict});

  final RoomSession session;
  final Verdict verdict;

  @override
  State<VerdictPage> createState() => _VerdictPageState();
}

class _VerdictPageState extends State<VerdictPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _strike = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  // 들어 올림 → 탕! → 살짝 튕김
  late final Animation<double> _angle = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: -0.35, end: -1.0), weight: 45),
    TweenSequenceItem(
      tween: Tween(
        begin: -1.0,
        end: 0.5,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 20,
    ),
    TweenSequenceItem(tween: Tween(begin: 0.5, end: 0.3), weight: 35),
  ]).animate(_strike);

  @override
  void initState() {
    super.initState();
    _strike.forward().then((_) {
      if (mounted) _strike.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _strike.dispose();
    super.dispose();
  }

  void _finish() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CodeEntryPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        backgroundColor: tokens.wall,
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 260,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedBuilder(
                      animation: _strike,
                      builder: (context, _) => CourtroomScene(
                        showPartyDesks: false,
                        sparkle: _strike.value > 0.6 ? 1 - _strike.value : 0,
                        judge: JudgeMascot(gavelAngle: _angle.value),
                      ),
                    ),
                    Positioned(
                      right: AppTokens.lg,
                      top: 70,
                      child: AnimatedBuilder(
                        animation: _strike,
                        builder: (context, _) {
                          final v = _strike.value;
                          final show = v > 0.6;
                          return AnimatedOpacity(
                            opacity: show ? 1 : 0,
                            duration: const Duration(milliseconds: 120),
                            child: Transform.scale(
                              scale: show ? 1 + (1 - v) : 0.5,
                              child: Text(
                                '탕!',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(color: tokens.gold),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppTokens.md),
              sliver: SliverList.list(
                children: [
                  _VerdictCard(
                    session: widget.session,
                    verdict: widget.verdict,
                  ),
                  const SizedBox(height: AppTokens.md),
                  const Disclaimer(),
                  const SizedBox(height: AppTokens.md),
                  FilledButton(onPressed: _finish, child: const Text('종료하기')),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerdictCard extends StatelessWidget {
  const _VerdictCard({required this.session, required this.verdict});

  final RoomSession session;
  final Verdict verdict;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final room = session.room;
    final winner = verdict.winner;

    final String headline;
    final String sub;
    if (winner == null) {
      headline = '무승부';
      sub = '두 분 모두 설득력 있었어요!';
    } else {
      headline = '${winner.label} 승소';
      final name = '"${room.stanceOf(winner)}"';
      sub = winner == session.mySide
          ? '축하해요! $name 주장이 받아들여졌어요.'
          : '$name 주장이 조금 더 설득력 있었어요. 멋진 변론이었어요!';
    }
    final headColor = winner?.color(context) ?? tokens.green;

    return Container(
      padding: const EdgeInsets.all(AppTokens.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tokens.goldLight, Colors.white],
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: tokens.gold, width: 2),
        boxShadow: [
          BoxShadow(
            color: tokens.gold.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '판 결',
            style: text.bodySmall?.copyWith(letterSpacing: 6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            headline,
            style: text.displaySmall?.copyWith(color: headColor),
            textAlign: TextAlign.center,
          ),
          Text(sub, style: text.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppTokens.lg),
          _TotalRow(verdict: verdict, room: session),
          const SizedBox(height: AppTokens.md),
          for (final c in Criterion.all) _CriterionRow(c: c, verdict: verdict),
          const SizedBox(height: AppTokens.md),
          _Section(
            icon: Icons.menu_book_rounded,
            title: '판정 이유',
            body: verdict.reason,
          ),
          const SizedBox(height: AppTokens.md),
          _Section(
            icon: Icons.handshake_outlined,
            title: '재판장의 절충안',
            body: verdict.compromise,
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.verdict, required this.room});

  final Verdict verdict;
  final RoomSession room;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(Side side) => Expanded(
      child: Column(
        children: [
          Text(
            '${side.label} · ${room.room.stanceOf(side)}',
            style: text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${verdict.scoresOf(side).total}',
            style: text.headlineSmall?.copyWith(color: side.color(context)),
          ),
        ],
      ),
    );
    return Row(
      children: [
        cell(Side.a),
        Text(':', style: text.headlineSmall),
        cell(Side.b),
      ],
    );
  }
}

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({required this.c, required this.verdict});

  final Criterion c;
  final Verdict verdict;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final a = c.pick(verdict.scoresA), b = c.pick(verdict.scoresB);

    Widget bar(int v, Color color) => ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: v / c.max,
        minHeight: 8,
        color: color,
        backgroundColor: tokens.ivoryDeep,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.sm),
      child: Column(
        children: [
          Text('${c.label} (${c.max})', style: text.bodySmall),
          const SizedBox(height: 2),
          Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$a',
                  style: text.bodySmall,
                  textAlign: TextAlign.left,
                ),
              ),
              Expanded(
                child: Transform.flip(flipX: true, child: bar(a, tokens.sideA)),
              ),
              const SizedBox(width: AppTokens.xs),
              Expanded(child: bar(b, tokens.sideB)),
              SizedBox(
                width: 24,
                child: Text(
                  '$b',
                  style: text.bodySmall,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppTokens.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusChip),
        border: Border.all(color: tokens.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: tokens.gold),
              const SizedBox(width: AppTokens.xs),
              Text(title, style: text.titleMedium),
            ],
          ),
          const SizedBox(height: AppTokens.xs),
          Text(body, style: text.bodyMedium),
        ],
      ),
    );
  }
}
