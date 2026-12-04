/// 앱 입력과 Firestore Rules에서 함께 사용하는 제한값.
abstract final class Limits {
  static const roomCodeLength = 6;
  static const nicknameMax = 12;
  static const topicMax = 60;
  static const stanceMax = 30;
  static const chatMax = 200;
  static const argumentMax = 500;
  static const writingDuration = Duration(seconds: 60);
}
