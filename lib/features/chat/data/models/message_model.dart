// File: lib/features/chat/data/models/message_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/message_entity.dart';

class MessageModel extends MessageEntity {
  const MessageModel({
    required super.id,
    required super.senderId,
    required super.text,
    required super.sentAt,
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parsedSentAt;
    final sentAtRaw = map['sentAt'];
    if (sentAtRaw is Timestamp) {
      parsedSentAt = sentAtRaw.toDate();
    } else if (sentAtRaw is String) {
      parsedSentAt = DateTime.tryParse(sentAtRaw) ?? DateTime.now();
    } else {
      parsedSentAt = DateTime.now();
    }

    return MessageModel(
      id: docId,
      senderId: map['senderId'] as String? ?? '',
      text: map['text'] as String? ?? '',
      sentAt: parsedSentAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'text': text,
      'sentAt': Timestamp.fromDate(sentAt),
    };
  }
}
