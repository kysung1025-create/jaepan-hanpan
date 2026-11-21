import 'room_info.dart';
import 'side.dart';

/// 화면 사이에 넘기는 "내가 들어간 방" 정보.
class RoomSession {
  const RoomSession({
    required this.room,
    required this.myUserId,
    required this.myNickname,
    required this.mySide,
  });

  final RoomInfo room;
  final String myUserId;
  final String myNickname;
  final Side mySide;

  bool get isHost => room.hostId == myUserId;
}
