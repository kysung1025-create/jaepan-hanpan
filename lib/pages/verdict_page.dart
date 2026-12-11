import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/room_session.dart';
import '../models/side.dart';
import '../models/verdict.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/court_art.dart';
import '../widgets/disclaimer.dart';
import '../widgets/sound_toggle.dart';
import 'code_entry_page.dart';

/// 5. 결과: 마스코트가 망치를 치고, 금색 판결 카드에 결과와 이유를 보여준다.
class VerdictPage extends StatefulWidget {
  const VerdictPage({
    super.key,
    required this.session,
    required this.verdict,
    this.names = const {},
  });

  final RoomSession session;
  final Verdict verdict;

  /// 원고·피고 닉네임. 없으면 '원고'/'피고'만 보여준다.
  final Map<Side, String> names;

  @override
  State<VerdictPage> createState() => _VerdictPageState();
}

class _VerdictPageState extends State<VerdictPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _strike = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  /// 망치가 내려치는 순간(0.6 이후) 법정 그림이 짧게 흔들린다.
  double get _shake {
    final v = _strike.value;
    if (v < 0.6) return 0;
    final t = (v - 0.6) / 0.4;
    return math.sin(t * math.pi * 4) * 6 * (1 - t);
  }

  bool _struck = false;

  @override
  void initState() {
    super.initState();
    // 망치가 법대에 닿는 순간(0.6)마다 "탕" 소리.
    _strike.addListener(() {
      if (!_struck && _strike.value >= 0.6) {
        _struck = true;
        SoundService.instance.gavel();
      }
    });
    unawaited(_strikeThreeTimes());
  }

  /// 탕! 탕! 탕! 세 번 내려친다.
  Future<void> _strikeThreeTimes() async {
    for (var i = 0; i < 3; i++) {
      if (!mounted) return;
      _struck = false;
      await _strike.forward(from: 0);
    }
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
                      builder: (context, _) => Transform.translate(
                        offset: Offset(0, _shake),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const CourtArt(region: Art.roomBench),
                            // 법대 위의 판사가 망치를 내려친다.
                            Align(
                              alignment: const Alignment(0, 0.55),
                              child: Transform.rotate(
                                angle: _strike.value < 0.6
                                    ? -0.08 * _strike.value / 0.6
                                    : 0.06 * (1 - _strike.value),
                                child: CharacterCard(
                                  art: const CourtArt.judge(),
                                  label: '판사',
                                  color: tokens.gold,
                                  width: 132,
                                  height: 160,
                                ),
                              ),
                            ),
                          ],
                        ),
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
                    Positioned(
                      left: AppTokens.sm,
                      top: MediaQuery.paddingOf(context).top + AppTokens.sm,
                      child: const SoundToggle(color: Colors.white),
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
                    names: widget.names,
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
  const _VerdictCard({
    required this.session,
    required this.verdict,
    required this.names,
  });

  final RoomSession session;
  final Verdict verdict;
  final Map<Side, String> names;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final room = session.room;
    final winner = verdict.winner;
    String who(Side side) {
      final name = names[side];
      return name == null || name.isEmpty ? side.label : '${side.label} $name';
    }

    final String headline;
    final String sub;
    if (winner == null) {
      headline = '무승부';
      sub = '${who(Side.a)}와(과) ${who(Side.b)}, 두 분 모두 설득력 있었어요!';
    } else {
      headline = '${winner.label} 승소';
      final stance = '"${room.stanceOf(winner)}"';
      sub = winner == session.mySide
          ? '축하해요! ${who(winner)}의 $stance 주장이 받아들여졌어요.'
          : '${who(winner)}의 $stance 주장이 조금 더 설득력 있었어요. 멋진 변론이었어요!';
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
          _TotalRow(verdict: verdict, room: session, names: names),
          const SizedBox(height: AppTokens.md),
          for (final c in Criterion.all) _CriterionRow(c: c, verdict: verdict),
          const SizedBox(height: AppTokens.md),
          _Section(
            icon: Icons.menu_book_rounded,
            title: '판정 이유',
            body: verdict.reason,
          ),
          if (verdict.sentence.isNotEmpty) ...[
            const SizedBox(height: AppTokens.md),
            _SentenceStamp(sentence: verdict.sentence),
          ],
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
  const _TotalRow({
    required this.verdict,
    required this.room,
    required this.names,
  });

  final Verdict verdict;
  final RoomSession room;
  final Map<Side, String> names;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(Side side) => Expanded(
      child: Column(
        children: [
          CourtAvatar.party(side, size: 48, borderColor: side.color(context)),
          const SizedBox(height: AppTokens.xs),
          Text(
            names[side] == null ? side.label : '${side.label} ${names[side]}',
            style: text.titleMedium?.copyWith(color: side.color(context)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '"${room.room.stanceOf(side)}"',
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

/// 판결 주문: 패소측에게 내리는 가벼운 벌칙을 도장 찍힌 문서처럼 보여준다.
class _SentenceStamp extends StatelessWidget {
  const _SentenceStamp({required this.sentence});

  final String sentence;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppTokens.md),
      decoration: BoxDecoration(
        color: tokens.plum,
        borderRadius: BorderRadius.circular(AppTokens.radiusChip),
        border: Border.all(color: tokens.gold, width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens.gold,
            ),
            child: Icon(Icons.gavel_rounded, color: tokens.plumDeep),
          ),
          const SizedBox(width: AppTokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '판결 주문',
                  style: text.titleLarge?.copyWith(color: tokens.goldLight),
                ),
                const SizedBox(height: 2),
                Text(
                  sentence,
                  style: text.bodyLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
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
