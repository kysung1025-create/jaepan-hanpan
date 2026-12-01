import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../core/limits.dart';
import '../court/court_controller.dart';
import '../court/court_state.dart';
import '../dev/dummy.dart';
import '../models/room_session.dart';
import '../models/side.dart';
import '../services/firebase_room_service.dart';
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
  late final FirebaseRoomService? _rooms;
  DummyCourtServer? _previewServer;
  late final CourtController _court;
  StreamSubscription<RoomSnapshot>? _roomSubscription;
  Timer? _judgingRetryTimer;
  bool _navigated = false;
  bool _judgingRequestInFlight = false;
  String? _roomError;
  String? _verdictError;
  String? _judgingError;
  DateTime? _nextJudgingRetryAt;

  RoomSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isNotEmpty) {
      _rooms = FirebaseRoomService();
      _court = CourtController(
        submit: (turnIndex, text) =>
            _rooms!.submitArgument(s.room.code, turnIndex, text),
        requestAdvance: () => _rooms!.advanceCourt(s.room.code),
      )..addListener(_onCourtChanged);
      _roomSubscription = _rooms!
          .watchRoom(s.room.code)
          .listen(
            _syncRoom,
            onError: (Object _) {
              if (mounted) {
                setState(
                  () => _roomError =
                      '재판 상태를 불러오지 못했어요. 네트워크와 Firebase 설정을 확인해 주세요.',
                );
              }
            },
          );
    } else {
      // Firebase가 초기화되지 않은 Widget Preview/기존 화면 테스트용.
      _rooms = null;
      _previewServer = DummyCourtServer(
        onChange: (snapshot) => _court.syncFromServer(
          phase: snapshot.phase,
          turnIndex: snapshot.turnIndex,
          isMyTurn: true,
          phaseEndsAt: snapshot.phaseEndsAt,
          turnSubmitted: snapshot.turnSubmitted,
        ),
      );
      _court = CourtController(
        submit: _previewServer!.submit,
        requestAdvance: _previewServer!.advance,
      )..addListener(_onCourtChanged);
      _previewServer!.start();
    }
  }

  @override
  void dispose() {
    _court.removeListener(_onCourtChanged);
    _court.dispose();
    _roomSubscription?.cancel();
    _judgingRetryTimer?.cancel();
    _previewServer?.dispose();
    _input.dispose();
    super.dispose();
  }

  void _onCourtChanged() {
    if (_court.state.phase == CourtPhase.done && !_navigated) {
      _navigated = true;
      unawaited(_openVerdict());
    }
  }

  void _syncRoom(RoomSnapshot snapshot) {
    final previousTurnIndex = _court.state.turnIndex;
    if (previousTurnIndex != snapshot.turnIndex) {
      _input.clear();
    }
    final opponentId = snapshot.participantIds.firstWhere(
      (id) => id != s.myUserId,
      orElse: () => '',
    );
    _court.syncFromServer(
      phase: snapshot.phase,
      turnIndex: snapshot.turnIndex,
      isMyTurn: snapshot.activeUserId == s.myUserId,
      phaseEndsAt: snapshot.phaseEndsAt,
      mySubmitted: snapshot.submittedUserIds.contains(s.myUserId),
      turnSubmitted: snapshot.submittedUserIds.contains(
        snapshot.activeUserId,
      ),
      opponentSubmitted:
          opponentId.isNotEmpty &&
          snapshot.submittedUserIds.contains(opponentId),
    );
    if (snapshot.phase == CourtPhase.judging && !_judgingRequestInFlight) {
      unawaited(_driveJudging());
      _judgingRetryTimer ??= Timer.periodic(const Duration(seconds: 15), (_) {
        unawaited(_driveJudging());
      });
    } else if (snapshot.phase != CourtPhase.judging) {
      _judgingRetryTimer?.cancel();
      _judgingRetryTimer = null;
    }
    if (_roomError != null && mounted) setState(() => _roomError = null);
  }

  Future<void> _driveJudging() async {
    if (_judgingRequestInFlight ||
        _rooms == null ||
        (_nextJudgingRetryAt != null &&
            DateTime.now().isBefore(_nextJudgingRetryAt!))) {
      return;
    }
    _judgingRequestInFlight = true;
    try {
      await _rooms.advanceCourt(s.room.code);
      _nextJudgingRetryAt = null;
      if (mounted && _judgingError != null) {
        setState(() => _judgingError = null);
      }
    } catch (error, stackTrace) {
      debugPrint('[CourtSessionPage] verdict request failed: $error');
      debugPrintStack(
        label: '[CourtSessionPage] verdict request stack trace',
        stackTrace: stackTrace,
      );
      // A failed AI request releases its Firestore lock. The room stream then
      // triggers another attempt while the case is still in the judging phase.
      _nextJudgingRetryAt = DateTime.now().add(const Duration(seconds: 15));
      if (mounted) {
        setState(
          () => _judgingError =
              '판결 연결에 실패해 다시 시도하고 있어요. Firebase AI 설정과 App Check 토큰을 확인해 주세요.',
        );
      }
    } finally {
      _judgingRequestInFlight = false;
    }
  }

  Future<void> _openVerdict() async {
    try {
      final verdict = _rooms == null
          ? Dummy.verdict
          : await _rooms.getVerdict(s.room.code);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => VerdictPage(session: s, verdict: verdict),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _navigated = false;
        _verdictError = '판결 결과를 불러오지 못했어요. 다시 시도해 주세요.';
      });
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('재판에서 나갈까요?'),
        content: const Text('화면을 나가도 제출한 변론은 재판 결과에 반영될 수 있어요.'),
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
      try {
        await _rooms?.leaveRoom(s.room.code);
      } catch (_) {
        // 네트워크가 끊겨도 사용자가 화면을 나갈 수 있게 한다.
      }
      if (!mounted) return;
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
              if (_verdictError != null) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_verdictError!, textAlign: TextAlign.center),
                      const SizedBox(height: AppTokens.md),
                      FilledButton(
                        onPressed: () {
                          setState(() => _verdictError = null);
                          _navigated = true;
                          unawaited(_openVerdict());
                        },
                        child: const Text('다시 불러오기'),
                      ),
                    ],
                  ),
                );
              }
              if (_roomError != null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.lg),
                    child: Text(_roomError!, textAlign: TextAlign.center),
                  ),
                );
              }
              return switch (st.phase) {
                CourtPhase.waiting => const LoadingView(
                  message: '재판을 준비하고 있어요…',
                ),
                CourtPhase.writing || CourtPhase.rebuttal =>
                  _writing(context, st),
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
    final turnSide = st.turnIndex.isEven ? Side.a : Side.b;
    final isRebuttal = st.turnIndex >= 2;
    final currentTurn = '${turnSide.label}측 ${isRebuttal ? '반론' : '변론'}';
    final color = turnSide.color(context);
    final urgent = st.isMyTurn && st.remainingSeconds <= 10 && !st.submitted;

    final String judgeLine;
    if (st.turnSubmitted) {
      judgeLine = '$currentTurn 제출 완료! 다음 순서로 넘어가고 있어요.';
    } else if (urgent) {
      judgeLine = '시간이 얼마 남지 않았어요! 마감되면 자동 제출돼요.';
    } else if (!st.isMyTurn) {
      judgeLine = '$currentTurn 차례예요. 상대가 제출하거나 1분이 지나면 다음 순서로 넘어갑니다.';
    } else {
      final stance = s.room.stanceOf(s.mySide);
      judgeLine = isRebuttal
          ? '상대방의 주장에 답하는 반론을 1분 안에 작성해 주세요.'
          : '"$stance" 입장을 1분 안에 변론해 주세요!';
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
          // A 변론 → B 변론 → A 반론 → B 반론 순서를 표시한다.
          Row(
            children: List.generate(4, (index) {
              final isCurrent = index == st.turnIndex;
              final isDone = index < st.turnIndex;
              final sideLabel = index.isEven ? 'A' : 'B';
              final stageLabel = index < 2 ? '변론' : '반론';
              final stepColor = (index.isEven ? Side.a : Side.b).color(context);
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: AppTokens.xs,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent ? stepColor : Colors.white,
                    borderRadius: BorderRadius.circular(AppTokens.radiusChip),
                    border: Border.all(color: stepColor),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${isDone ? '✓ ' : ''}$sideLabel $stageLabel',
                      style: text.labelSmall?.copyWith(
                        color: isCurrent ? Colors.white : stepColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: AppTokens.sm),
          // 현재 차례의 타이머
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TimerDial(
                seconds: st.remainingSeconds,
                progress: st.progress,
                color: urgent ? tokens.danger : color,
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
                hintText: st.isMyTurn
                    ? (isRebuttal
                          ? '상대방의 변론에 답해 보세요.'
                          : '근거를 들어 입장을 주장해 보세요.')
                    : '상대방의 차례입니다. 잠시 기다려 주세요.',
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
            label: Text(
              st.submitted
                  ? '제출 완료'
                  : isRebuttal
                  ? '반론 제출하기'
                  : '변론 제출하기',
            ),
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
          Text('양측의 변론과 반론을 꼼꼼히 비교하는 중…', style: text.bodyMedium),
          if (_judgingError != null) ...[
            const SizedBox(height: AppTokens.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.lg),
              child: Text(
                _judgingError!,
                style: text.bodySmall?.copyWith(color: context.tokens.danger),
                textAlign: TextAlign.center,
              ),
            ),
          ],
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

