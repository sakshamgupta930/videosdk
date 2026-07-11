// File: lib/features/call/data/repositories/call_repository_impl.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/call_entity.dart';
import '../../domain/repositories/call_repository.dart';
import '../models/call_model.dart';

class CallRepositoryImpl implements CallRepository {
  final FirebaseFirestore _firestore;

  CallRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String> createCall({
    required String callerId,
    required String receiverId,
    required Map<String, dynamic> offer,
  }) async {
    final callRef = _firestore.collection('calls').doc();
    final callModel = CallModel(
      id: callRef.id,
      callerId: callerId,
      receiverId: receiverId,
      status: 'calling',
      offer: offer,
      createdAt: DateTime.now(),
      callerCandidates: [],
      receiverCandidates: [],
    );
    await callRef.set(callModel.toMap());
    return callRef.id;
  }

  @override
  Stream<CallEntity?> listenToCall(String callId) {
    return _firestore.collection('calls').doc(callId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return CallModel.fromMap(snapshot.data()!, snapshot.id);
    });
  }

  @override
  Stream<CallEntity?> listenForIncomingCalls(String userId) {
    return _firestore
        .collection('calls')
        .where('receiverId', isEqualTo: userId)
        .where('status', isEqualTo: 'calling')
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      // Sort by createdAt descending locally to get the newest call first
      final docs = snapshot.docs.map((doc) => CallModel.fromMap(doc.data(), doc.id)).toList();
      docs.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return docs.first;
    });
  }

  @override
  Future<void> acceptCall(String callId, Map<String, dynamic> answer) async {
    await _firestore.collection('calls').doc(callId).update({
      'status': 'connecting',
      'answer': answer,
    });
  }

  @override
  Future<void> declineCall(String callId) async {
    await _firestore.collection('calls').doc(callId).update({
      'status': 'declined',
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> endCall(String callId) async {
    await _firestore.collection('calls').doc(callId).update({
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> addIceCandidate(String callId, Map<String, dynamic> candidate, bool isCaller) async {
    final fieldName = isCaller ? 'callerCandidates' : 'receiverCandidates';
    await _firestore.collection('calls').doc(callId).update({
      fieldName: FieldValue.arrayUnion([candidate]),
    });
  }
}
