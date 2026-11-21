import 'package:flutter/material.dart';

import '../core/limits.dart';
import '../court/court_controller.dart';
import '../court/court_state.dart';
import '../dev/dummy.dart';
import '../models/room_session.dart';
import '../theme/app_theme.dart';
import '../widgets/judge_mascot.dart';
import '../widgets/state_views.dart';
import 'code_entry_page.dart';
import 'verdict_page.dart';

/// 4. 재판 진행: 위쪽 재판관석, 가운데 타이머, 아래 주장 입력창.
///
/// 작성 중 → 판단 중 같은 단계 변화는 화면 이동 없이 [CourtState.phase]로 그린다.
class CourtSessionPage extends StatefulWidget {
  const CourtSessionPage({super.key, required this.session});

  final RoomSession session;

  @override
  State<CourtSessionPage> createState() => _CourtSessionPageState();
}

class _CourtSessionPageState extends State<CourtSessionPage> {
  final _input = TextEditingController();
  late final DummyCourtServer _server;
  late final CourtController _court;
  bool _navigated = false;

  RoomSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    // TODO(5단계): SubmissionRepository + Cloud Functions + 방 문서 스트림으로 교체.
    _server = DummyCourtServer(
      onChange: (snap) {
        _court.syncFromServer(
          phase: snap.phase,
          phaseEndsAt: snap.phaseEndsAt,
          opponentSubmitted: snap.opponentSubmitted,
        );
      },
    );
    _court = CourtController(
      submit: _server.submit,
      requestAdvance: _server.advance,
    )..addListener(_onCourtChanged);
    _server.start();
  }

  @override
  void dispose() {
    _court.removeListener(_onCourtChanged);
    _court.dispose();
    _server.dispose();
    _input.dispose();
    super.dispose();
  }

  void _onCourtChanged() {
    if (_court.state.phase == CourtPhase.done && !_navigated) {
      _navigated = true;
      // TODO(6단계): verdicts/final 문서에서 읽어 온다.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => VerdictPage(session: s, verdict: Dummy.verdict),
        ),
      );
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('재판에서 나갈까요?'),
        content: const Text('지금 나가면 이번 재판은 진행되지 않아요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('계속하기'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('나가기'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      // TODO(5단계): RoomService.leaveRoom 으로 이탈을 상대에게 알린다.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const CodeEntryPage()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: tokens.wall,
        appBar: AppBar(
          backgroundColor: tokens.wall,
          leading: IconButton(
            onPressed: _confirmLeave,
            icon: const Icon(Icons.close_rounded),
            tooltip: '나가기',
          ),
          title: Text(
            s.room.topic,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _court,
            builder: (context, _) {
              final st = _court.state;
              return switch (st.phase) {
                CourtPhase.waiting => const LoadingView(
                  message: '재판을 준비하고 있어요…',
                ),
                CourtPhase.writing => _writing(context, st),
                CourtPhase.judging || CourtPhase.done => _judging(context),
              };
            },
          ),
        ),
      ),
    );
  }

  Widget _writing(BuildContext context, CourtState st) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final color = s.mySide.color(context);
    final urgent = st.remainingSeconds <= 10 && !st.submitted;

    final String judgeLine;
    if (st.submitted && st.opponentSubmitted) {
      judgeLine = '양측 변론 접수 완료! 곧 판결합니다.';
    } else if (st.submitted) {
      judgeLine = '제출 완료! 상대방 변론을 기다리고 있어요.';
    } else if (urgent) {
      judgeLine = '시간이 얼마 남지 않았어요! 마감되면 자동 제출돼요.';
    } else {
      judgeLine = '1분 동안 "${s.room.stanceOf(s.mySide)}" 입장을 변론해 주세요!';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.md,
        0,
        AppTokens.md,
        AppTokens.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 재판관석
          Row(
            children: [
              const JudgeMascot(size: 72),
              const SizedBox(width: AppTokens.sm),
              Expanded(child: _SpeechBubble(text: judgeLine)),
            ],
          ),
          const SizedBox(height: AppTokens.md),
          // 타이머 + 제출 현황
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _SubmitStatus(
                label: '나 (${s.mySide.label})',
                color: color,
                done: st.submitted,
              ),
              _TimerDial(
                seconds: st.remainingSeconds,
                progress: st.progress,
                color: urgent ? tokens.danger : color,
              ),
              _SubmitStatus(
                label: '상대 (${s.mySide.opposite.label})',
                color: s.mySide.opposite.color(context),
                done: st.opponentSubmitted,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.md),
          // 주장 입력창
          Expanded(
            child: TextField(
              controller: _input,
              readOnly: !st.canEdit,
              onChanged: _court.updateDraft,
              maxLength: Limits.argumentMax,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText: '근거를 들어 주장해 보세요. 상대의 반론을 미리 짚으면 점수가 올라가요!',
                fillColor: st.canEdit ? Colors.white : tokens.ivoryDeep,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusChip),
                  borderSide: BorderSide(color: color, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusChip),
                  borderSide: BorderSide(color: color, width: 2.5),
                ),
              ),
            ),
          ),
          if (st.error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.xs),
              child: Text(
                st.error!,
                style: text.bodySmall?.copyWith(color: tokens.danger),
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: AppTokens.sm),
          FilledButton.icon(
            onPressed: st.canEdit ? _court.submit : null,
            style: FilledButton.styleFrom(backgroundColor: color),
            icon: st.submitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    st.submitted
                        ? Icons.check_circle_rounded
                        : Icons.send_rounded,
                  ),
            label: Text(st.submitted ? '제출 완료' : '변론 제출하기'),
          ),
        ],
      ),
    );
  }

  Widget _judging(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const JudgeMascot(size: 160, blink: 1),
          const SizedBox(height: AppTokens.md),
          Text('재판장이 판결문을 쓰고 있어요', style: text.titleLarge),
          const SizedBox(height: AppTokens.xs),
          Text('양측 변론을 꼼꼼히 비교하는 중…', style: text.bodyMedium),
          const SizedBox(height: AppTokens.lg),
          const SizedBox(width: 160, child: LinearProgressIndicator()),
        ],
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(text),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.md,
          vertical: AppTokens.sm,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTokens.radiusChip),
          border: Border.all(color: tokens.line),
        ),
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}

class _TimerDial extends StatelessWidget {
  const _TimerDial({
    required this.seconds,
    required this.progress,
    required this.color,
  });

  final int seconds;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SizedBox.square(
      dimension: 112,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 9,
            color: color,
            backgroundColor: tokens.line,
            strokeCap: StrokeCap.round,
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$seconds',
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(color: color, height: 1),
                ),
                Text('초', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitStatus extends StatelessWidget {
  const _SubmitStatus({
    required this.label,
    required this.color,
    required this.done,
  });

  final String label;
  final Color color;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 88,
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Icon(
              done ? Icons.check_circle_rounded : Icons.edit_note_rounded,
              key: ValueKey(done),
              color: done ? color : context.tokens.navySoft,
              size: 32,
            ),
          ),
          Text(label, style: text.bodySmall, textAlign: TextAlign.center),
          Text(
            done ? '제출 완료' : '작성 중…',
            style: text.bodySmall?.copyWith(
              color: done ? color : null,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
