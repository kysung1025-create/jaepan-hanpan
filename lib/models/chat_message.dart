import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.userId,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String text;
  final DateTime createdAt;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    final createdAt = map['createdAt'];
    return ChatMessage(
      id: id,
      userId: map['userId'] as String? ?? '',
      text: map['text'] as String? ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
    );
  }
}
