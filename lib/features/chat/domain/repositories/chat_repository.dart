// File: lib/features/chat/domain/repositories/chat_repository.dart
import '../entities/message_entity.dart';

abstract class ChatRepository {
  Future<void> sendMessage(String callId, String senderId, String text);
  Stream<List<MessageEntity>> getMessagesStream(String callId);
}
