// File: lib/features/call/presentation/screens/call_ended_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/call_provider.dart';
import 'pre_join_screen.dart';

class CallEndedScreen extends ConsumerWidget {
  final int durationSeconds;
  final String targetUserId;
  final String status;

  const CallEndedScreen({
    super.key,
    required this.durationSeconds,
    required this.targetUserId,
    required this.status,
  });

  String _formatDuration(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _getStatusText() {
    switch (status) {
      case 'declined':
        return 'Call Declined';
      case 'failed':
        return 'Call Failed';
      default:
        return 'Call Ended';
    }
  }

  IconData _getStatusIcon() {
    switch (status) {
      case 'declined':
        return Icons.call_missed_rounded;
      case 'failed':
        return Icons.error_outline_rounded;
      default:
        return Icons.call_end_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(13),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withAlpha(26)),
                ),
                child: Icon(
                  _getStatusIcon(),
                  size: 80,
                  color: status == 'failed' ? Colors.redAccent : Colors.cyanAccent,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _getStatusText(),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Duration',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white38,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDuration(durationSeconds),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 48),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (targetUserId.isNotEmpty) ...[
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent,
                          foregroundColor: const Color(0xFF0F2027),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          ref.read(callControllerProvider.notifier).resetToIdle();
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => PreJoinScreen(
                                targetUserId: targetUserId,
                                targetUserName: 'User',
                                isIncoming: false,
                              ),
                            ),
                          );
                        },
                        child: const Text('Call Again', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 16),
                    ],
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white30),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        ref.read(callControllerProvider.notifier).resetToIdle();
                        Navigator.of(context).pop();
                      },
                      child: const Text('Back Home'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
