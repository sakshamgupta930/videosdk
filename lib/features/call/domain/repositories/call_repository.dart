// File: lib/features/call/domain/repositories/call_repository.dart
import '../entities/call_entity.dart';

abstract class CallRepository {
  Future<String> createCall({
    required String callerId,
    required String receiverId,
    required Map<String, dynamic> offer,
  });

  Stream<CallEntity?> listenToCall(String callId);

  Stream<CallEntity?> listenForIncomingCalls(String userId);

  Future<void> acceptCall(String callId, Map<String, dynamic> answer);

  Future<void> declineCall(String callId);

  Future<void> endCall(String callId);

  Future<void> addIceCandidate(String callId, Map<String, dynamic> candidate, bool isCaller);
}
