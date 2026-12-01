import 'side.dart';

class Participant {
  const Participant({
    required this.userId,
    required this.nickname,
    required this.side,
  });

  final String userId;
  final String nickname;
  final Side side;

  factory Participant.fromMap(String userId, Map<String, dynamic> map) =>
      Participant(
        userId: userId,
        nickname: map['nickname'] as String? ?? '참가자',
        side: Side.fromCode(map['side'] as String),
      );
}
