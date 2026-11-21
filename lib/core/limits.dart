/// 비용·남용 방지를 위한 공통 제한값. 서버(Cloud Functions, Rules)와 값을 맞춘다.
abstract final class Limits {
  static const roomCodeLength = 6;
  static const nicknameMax = 12;
  static const topicMax = 60;
  static const stanceMax = 30;
  static const chatMax = 200;
  static const argumentMax = 500;
  static const writingDuration = Duration(seconds: 60);
}
