// File: lib/features/chat/presentation/providers/chat_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/providers.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../call/presentation/providers/call_provider.dart';
import '../../domain/entities/message_entity.dart';

// Only extract the call ID so the stream doesn't restart when unrelated
// CallState fields (like durationSeconds) change every second.
final _activeCallIdProvider = Provider<String?>((ref) {
  return ref.watch(callControllerProvider.select((s) => s.activeCall?.id));
});

final chatMessagesProvider = StreamProvider<List<MessageEntity>>((ref) {
  final callId = ref.watch(_activeCallIdProvider);
  if (callId == null) {
    return Stream.value(<MessageEntity>[]);
  }
  return ref.watch(chatRepositoryProvider).getMessagesStream(callId);
});


final chatControllerProvider = Provider((ref) {
  return ChatController(ref);
});

class ChatController {
  final Ref _ref;

  ChatController(this._ref);

  Future<void> sendMessage(String text) async {
    final activeCall = _ref.read(callControllerProvider).activeCall;
    final currentUser = _ref.read(authControllerProvider).value;
    if (activeCall == null || currentUser == null || text.trim().isEmpty) return;

    await _ref.read(chatRepositoryProvider).sendMessage(
          activeCall.id,
          currentUser.uid,
          text.trim(),
        );
  }
}
