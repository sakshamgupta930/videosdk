// File: lib/features/chat/data/repositories/chat_repository_impl.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../models/message_model.dart';

class ChatRepositoryImpl implements ChatRepository {
  final FirebaseFirestore _firestore;

  ChatRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<void> sendMessage(String callId, String senderId, String text) async {
    final messageRef = _firestore
        .collection('calls')
        .doc(callId)
        .collection('messages')
        .doc();

    final messageModel = MessageModel(
      id: messageRef.id,
      senderId: senderId,
      text: text,
      sentAt: DateTime.now(),
    );

    await messageRef.set(messageModel.toMap());
  }

  @override
  Stream<List<MessageEntity>> getMessagesStream(String callId) {
    return _firestore
        .collection('calls')
        .doc(callId)
        .collection('messages')
        .orderBy('sentAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }
}
