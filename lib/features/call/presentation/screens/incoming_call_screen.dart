// File: lib/features/call/presentation/screens/incoming_call_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/call_provider.dart';
import 'pre_join_screen.dart';

class IncomingCallScreen extends ConsumerWidget {
  const IncomingCallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final callState = ref.watch(callControllerProvider);
    final notifier = ref.read(callControllerProvider.notifier);

    // If call status changes from incoming, pop this screen
    ref.listen(callControllerProvider, (prev, next) {
      if (next.status != 'incoming') {
        Navigator.of(context).pop();
      }
    });

    final call = callState.activeCall;
    if (call == null) {
      return const SizedBox();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').doc(call.callerId).snapshots(),
          builder: (context, snapshot) {
            String callerName = 'Unknown User';
            if (snapshot.hasData && snapshot.data?.data() != null) {
              callerName = snapshot.data!.data()!['name'] as String? ?? 'Unknown User';
            }

            return Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(13),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withAlpha(26)),
                      ),
                      child: const Icon(
                        Icons.phone_callback_rounded,
                        size: 80,
                        color: Colors.cyanAccent,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      callerName,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Incoming Video Call...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Decline Button
                    Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.redAccent,
                          child: IconButton(
                            icon: const Icon(Icons.call_end_rounded, color: Colors.white, size: 32),
                            onPressed: () {
                              notifier.declineCall();
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Decline',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(width: 64),
                    // Accept Button
                    Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.greenAccent,
                          child: IconButton(
                            icon: const Icon(Icons.call_rounded, color: Color(0xFF0F2027), size: 32),
                            onPressed: () {
                              Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => PreJoinScreen(
                                      targetUserId: call.callerId,
                                      targetUserName: callerName,
                                      isIncoming: true,
                                    ),
                                  ),
                                );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Accept',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
