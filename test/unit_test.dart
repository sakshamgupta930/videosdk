// File: test/unit_test.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:connectnow/features/authentication/data/models/user_model.dart';
import 'package:connectnow/features/call/data/models/call_model.dart';
import 'package:connectnow/features/call/presentation/providers/call_provider.dart';

void main() {
  group('Firestore Model Serialization & Signalling Parser Tests', () {
    test('UserModel.fromMap should correctly deserialize Firestore data', () {
      final timestamp = Timestamp.now();
      final map = {
        'uid': 'user_123',
        'name': 'Test User',
        'isOnline': true,
        'lastSeen': timestamp,
      };

      final user = UserModel.fromMap(map);

      expect(user.uid, 'user_123');
      expect(user.name, 'Test User');
      expect(user.isOnline, true);
      expect(user.lastSeen.millisecondsSinceEpoch, timestamp.toDate().millisecondsSinceEpoch);
    });

    test('CallModel.fromMap & toMap should serialize and deserialize call signalling data correctly', () {
      final now = Timestamp.now();
      final map = {
        'callerId': 'caller_abc',
        'receiverId': 'receiver_xyz',
        'status': 'calling',
        'offer': {'sdp': 'v=0\no=- 12345 2 IN IP4 127.0.0.1...', 'type': 'offer'},
        'answer': null,
        'createdAt': now,
        'endedAt': null,
        'callerCandidates': [
          {'candidate': 'candidate:1 1 UDP 2130706431 127.0.0.1 5000 typ host', 'sdpMid': '0', 'sdpMLineIndex': 0}
        ],
        'receiverCandidates': <Map<String, dynamic>>[],
      };

      final call = CallModel.fromMap(map, 'call_doc_999');

      expect(call.id, 'call_doc_999');
      expect(call.callerId, 'caller_abc');
      expect(call.receiverId, 'receiver_xyz');
      expect(call.status, 'calling');
      expect(call.offer?['type'], 'offer');
      expect(call.createdAt?.millisecondsSinceEpoch, now.toDate().millisecondsSinceEpoch);
      expect(call.callerCandidates.length, 1);
      expect(call.callerCandidates.first['sdpMid'], '0');

      // Test toMap serialization
      final callMap = call.toMap();
      expect(callMap['callerId'], 'caller_abc');
      expect(callMap['status'], 'calling');
      expect(callMap['offer']['type'], 'offer');
    });
  });

  group('Call State Transition Tests', () {
    test('CallState should transition state with copyWith correctly', () {
      final state = CallState(status: 'idle');
      expect(state.status, 'idle');
      expect(state.activeCall, isNull);

      final newState = state.copyWith(
        status: 'calling',
        isMicEnabled: false,
      );

      expect(newState.status, 'calling');
      expect(newState.isMicEnabled, false);
      expect(newState.isCameraEnabled, true); // should remain unchanged
    });
  });
}
