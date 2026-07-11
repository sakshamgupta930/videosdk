// File: lib/features/call/domain/entities/call_entity.dart
class CallEntity {
  final String id;
  final String callerId;
  final String receiverId;
  final String status; // idle, calling, incoming, connecting, connected, declined, ended, failed
  final Map<String, dynamic>? offer;
  final Map<String, dynamic>? answer;
  final DateTime? createdAt;
  final DateTime? endedAt;
  final List<Map<String, dynamic>> callerCandidates;
  final List<Map<String, dynamic>> receiverCandidates;

  const CallEntity({
    required this.id,
    required this.callerId,
    required this.receiverId,
    required this.status,
    this.offer,
    this.answer,
    this.createdAt,
    this.endedAt,
    required this.callerCandidates,
    required this.receiverCandidates,
  });
}
