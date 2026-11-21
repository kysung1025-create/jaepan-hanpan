// 1~2단계용 더미 데이터. 3단계(Firebase 연결)에서 Repository로 교체하고 삭제한다.
import 'dart:math';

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
