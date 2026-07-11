// File: lib/features/call/data/models/call_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/call_entity.dart';

class CallModel extends CallEntity {
  const CallModel({
    required super.id,
    required super.callerId,
    required super.receiverId,
    required super.status,
    super.offer,
    super.answer,
    super.createdAt,
    super.endedAt,
    required super.callerCandidates,
    required super.receiverCandidates,
  });

  factory CallModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime? parsedCreatedAt;
    final createdAtRaw = map['createdAt'];
    if (createdAtRaw is Timestamp) {
      parsedCreatedAt = createdAtRaw.toDate();
    } else if (createdAtRaw is String) {
      parsedCreatedAt = DateTime.tryParse(createdAtRaw);
    }

    DateTime? parsedEndedAt;
    final endedAtRaw = map['endedAt'];
    if (endedAtRaw is Timestamp) {
      parsedEndedAt = endedAtRaw.toDate();
    } else if (endedAtRaw is String) {
      parsedEndedAt = DateTime.tryParse(endedAtRaw);
    }

    final callerCand = (map['callerCandidates'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    final receiverCand = (map['receiverCandidates'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];

    return CallModel(
      id: docId,
      callerId: map['callerId'] as String? ?? '',
      receiverId: map['receiverId'] as String? ?? '',
      status: map['status'] as String? ?? 'idle',
      offer: map['offer'] != null ? Map<String, dynamic>.from(map['offer'] as Map) : null,
      answer: map['answer'] != null ? Map<String, dynamic>.from(map['answer'] as Map) : null,
      createdAt: parsedCreatedAt,
      endedAt: parsedEndedAt,
      callerCandidates: callerCand,
      receiverCandidates: receiverCand,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'callerId': callerId,
      'receiverId': receiverId,
      'status': status,
      'offer': offer,
      'answer': answer,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
      'callerCandidates': callerCandidates,
      'receiverCandidates': receiverCandidates,
    };
  }

  CallModel copyWith({
    String? id,
    String? callerId,
    String? receiverId,
    String? status,
    Map<String, dynamic>? offer,
    Map<String, dynamic>? answer,
    DateTime? createdAt,
    DateTime? endedAt,
    List<Map<String, dynamic>>? callerCandidates,
    List<Map<String, dynamic>>? receiverCandidates,
  }) {
    return CallModel(
      id: id ?? this.id,
      callerId: callerId ?? this.callerId,
      receiverId: receiverId ?? this.receiverId,
      status: status ?? this.status,
      offer: offer ?? this.offer,
      answer: answer ?? this.answer,
      createdAt: createdAt ?? this.createdAt,
      endedAt: endedAt ?? this.endedAt,
      callerCandidates: callerCandidates ?? this.callerCandidates,
      receiverCandidates: receiverCandidates ?? this.receiverCandidates,
    );
  }
}
