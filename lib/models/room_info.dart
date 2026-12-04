import 'side.dart';

/// 방 기본 정보. 호스트가 주제와 양측 입장을 정한다.
class RoomInfo {
  const RoomInfo({
    required this.code,
    required this.topic,
    required this.stanceA,
    required this.stanceB,
    required this.hostId,
  });

  final String code;
  final String topic;
  final String stanceA;
  final String stanceB;
  final String hostId;

  String stanceOf(Side side) => side == Side.a ? stanceA : stanceB;

  factory RoomInfo.fromMap(Map<String, dynamic> map) => RoomInfo(
    code: map['code'] as String,
    topic: map['topic'] as String,
    stanceA: map['stanceA'] as String,
    stanceB: map['stanceB'] as String,
    hostId: map['hostId'] as String,
  );
}
