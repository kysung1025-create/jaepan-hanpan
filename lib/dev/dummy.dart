// 1~2단계용 더미 데이터. 3단계(Firebase 연결)에서 Repository로 교체하고 삭제한다.
import 'dart:async';
import 'dart:math';

import '../core/limits.dart';
import '../court/court_state.dart';

import '../models/participant.dart';
import '../models/room_info.dart';
import '../models/side.dart';
import '../models/verdict.dart';

abstract final class Dummy {
  static const myUserId = 'me';
  static const opponentId = 'opponent';

  static String newRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  static RoomInfo joinedRoom(String code) => RoomInfo(
    code: code,
    topic: '탕수육, 부어 먹을까 찍어 먹을까?',
    stanceA: '부먹',
    stanceB: '찍먹',
    hostId: opponentId,
  );

  static Participant opponent(Side side) =>
      Participant(userId: opponentId, nickname: '상대방', side: side);

  static const verdict = Verdict(
    scoresA: Scores(logic: 22, evidence: 17, rebuttal: 15, clarity: 16),
    scoresB: Scores(logic: 24, evidence: 19, rebuttal: 18, clarity: 15),
    winner: Side.b,
    reason:
        '두 분 모두 진심이 느껴지는 변론이었어요! B측은 바삭한 식감이 유지된다는 점을 '
        '구체적으로 설명하고, 부먹파의 "소스가 골고루 밴다"는 주장도 짚어서 조금 더 설득력이 있었어요. '
        'A측은 따뜻한 소스의 매력을 잘 전달했지만 근거가 조금 부족했어요.',
    compromise: '반은 부어서, 반은 찍어서! 접시를 나누면 둘 다 행복한 식탁이 됩니다.',
  );
}

/// 2단계용 가짜 재판 서버. 5단계에서 Firestore + Cloud Functions로 교체한다.
///
/// 시작하면 writing(1분) → 상대가 8초 뒤 제출 → 전환 요청 시 judging → 2초 뒤 done.
class DummyCourtServer {
  DummyCourtServer({required this.onChange});

  final void Function(DummyCourtSnapshot snapshot) onChange;
  final _timers = <Timer>[];
  var _snap = const DummyCourtSnapshot(phase: CourtPhase.waiting);

  void start() {
    _set(
      DummyCourtSnapshot(
        phase: CourtPhase.writing,
        phaseEndsAt: DateTime.now().add(Limits.writingDuration),
      ),
    );
    _timers.add(
      Timer(const Duration(seconds: 8), () {
        _set(_snap.copyWith(opponentSubmitted: true));
      }),
    );
  }

  Future<void> submit(String text) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  Future<void> advance() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (_snap.phase != CourtPhase.writing) return;
    _set(_snap.copyWith(phase: CourtPhase.judging));
    _timers.add(
      Timer(const Duration(seconds: 2), () {
        _set(_snap.copyWith(phase: CourtPhase.done));
      }),
    );
  }

  void _set(DummyCourtSnapshot s) {
    _snap = s;
    onChange(s);
  }

  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
  }
}

class DummyCourtSnapshot {
  const DummyCourtSnapshot({
    required this.phase,
    this.phaseEndsAt,
    this.opponentSubmitted = false,
  });

  final CourtPhase phase;
  final DateTime? phaseEndsAt;
  final bool opponentSubmitted;

  DummyCourtSnapshot copyWith({CourtPhase? phase, bool? opponentSubmitted}) =>
      DummyCourtSnapshot(
        phase: phase ?? this.phase,
        phaseEndsAt: phaseEndsAt,
        opponentSubmitted: opponentSubmitted ?? this.opponentSubmitted,
      );
}
