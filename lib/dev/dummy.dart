// Firebase 연결 없이 화면을 미리 볼 때 쓰는 예시 데이터.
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
        '두 분 모두 진심이 느껴지는 변론이었어요! 피고는 바삭한 식감이 유지된다는 점을 '
        '구체적으로 설명하고, 부먹파의 "소스가 골고루 밴다"는 주장도 짚어서 조금 더 설득력이 있었어요. '
        '원고는 따뜻한 소스의 매력을 잘 전달했지만 근거가 조금 부족했어요.',
    compromise: '반은 부어서, 반은 찍어서! 접시를 나누면 둘 다 행복한 식탁이 됩니다.',
    sentence: '패소측은 다음 탕수육을 시킬 때 소스를 따로 담아 오도록 한다!',
  );
}

/// Firebase 연결 없이 재판 화면을 미리 볼 때 쓰는 가짜 재판 흐름.
///
/// 네 차례의 1분 작성 단계를 거쳐 판결 화면을 미리 보여준다.
class DummyCourtServer {
  DummyCourtServer({required this.onChange});

  final void Function(DummyCourtSnapshot snapshot) onChange;
  final _timers = <Timer>[];
  var _snap = const DummyCourtSnapshot(phase: CourtPhase.waiting);

  void start() {
    _set(
      DummyCourtSnapshot(
        phase: CourtPhase.writing,
        turnIndex: 0,
        isMyTurn: true,
        phaseEndsAt: DateTime.now().add(Limits.writingDuration),
      ),
    );
  }

  Future<void> submit(int turnIndex, String text) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _set(_snap.copyWith(turnSubmitted: true));
  }

  Future<void> advance() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (_snap.phase != CourtPhase.writing &&
        _snap.phase != CourtPhase.rebuttal) {
      return;
    }
    if (_snap.turnIndex < 3) {
      final next = _snap.turnIndex + 1;
      _set(
        _snap.copyWith(
          phase: next < 2 ? CourtPhase.writing : CourtPhase.rebuttal,
          turnIndex: next,
          isMyTurn: true,
          turnSubmitted: false,
          phaseEndsAt: DateTime.now().add(Limits.writingDuration),
        ),
      );
      return;
    }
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
    this.turnIndex = -1,
    this.isMyTurn = false,
    this.phaseEndsAt,
    this.turnSubmitted = false,
    this.opponentSubmitted = false,
  });

  final CourtPhase phase;
  final int turnIndex;
  final bool isMyTurn;
  final DateTime? phaseEndsAt;
  final bool turnSubmitted;
  final bool opponentSubmitted;

  DummyCourtSnapshot copyWith({
    CourtPhase? phase,
    int? turnIndex,
    bool? isMyTurn,
    DateTime? phaseEndsAt,
    bool? turnSubmitted,
    bool? opponentSubmitted,
  }) =>
      DummyCourtSnapshot(
        phase: phase ?? this.phase,
        turnIndex: turnIndex ?? this.turnIndex,
        isMyTurn: isMyTurn ?? this.isMyTurn,
        phaseEndsAt: phaseEndsAt ?? this.phaseEndsAt,
        turnSubmitted: turnSubmitted ?? this.turnSubmitted,
        opponentSubmitted: opponentSubmitted ?? this.opponentSubmitted,
      );
}
