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
}
