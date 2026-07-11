// File: lib/features/call/presentation/screens/pre_join_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../providers/call_provider.dart';
import 'active_call_screen.dart';

class PreJoinScreen extends ConsumerStatefulWidget {
  final String targetUserId;
  final String targetUserName;
  final bool isIncoming;

  const PreJoinScreen({
    super.key,
    required this.targetUserId,
    required this.targetUserName,
    required this.isIncoming,
  });

  @override
  ConsumerState<PreJoinScreen> createState() => _PreJoinScreenState();
}

class _PreJoinScreenState extends ConsumerState<PreJoinScreen> {
  @override
  void initState() {
    super.initState();
    // Start local camera preview after navigation transition completes
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      await ref.read(callControllerProvider.notifier).startLocalPreview();
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _onJoin() async {
    final notifier = ref.read(callControllerProvider.notifier);
    if (widget.isIncoming) {
      await notifier.acceptCall();
    } else {
      await notifier.makeCall(widget.targetUserId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(callControllerProvider);
    final notifier = ref.read(callControllerProvider.notifier);

    // Watch for connection error or transition
    ref.listen(callControllerProvider, (prev, next) {
      if (next.errorMessage != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(next.errorMessage!)));
      }

      if ((next.status == 'calling' ||
              next.status == 'connecting' ||
              next.status == 'connected') &&
          next.activeCall != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ActiveCallScreen()),
        );
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            Text(
              widget.isIncoming ? 'Join Incoming Call' : 'Prepare Call',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Connecting with ${widget.targetUserName}',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withAlpha(153),
              ),
            ),
            Expanded(
              child: Center(
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withAlpha(26)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (callState.isCameraEnabled)
                        RTCVideoView(
                          notifier.localRenderer,
                          mirror: true,
                          objectFit:
                              RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: Colors.white.withAlpha(26),
                              child: const Icon(
                                Icons.videocam_off,
                                size: 40,
                                color: Colors.white60,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Camera is off',
                              style: TextStyle(color: Colors.white60),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Mic toggle
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: callState.isMicEnabled
                        ? Colors.white.withAlpha(26)
                        : Colors.redAccent,
                    child: IconButton(
                      icon: Icon(
                        callState.isMicEnabled ? Icons.mic : Icons.mic_off,
                        color: Colors.white,
                      ),
                      onPressed: notifier.toggleMic,
                    ),
                  ),
                  const SizedBox(width: 24),
                  // Camera toggle
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: callState.isCameraEnabled
                        ? Colors.white.withAlpha(26)
                        : Colors.redAccent,
                    child: IconButton(
                      icon: Icon(
                        callState.isCameraEnabled
                            ? Icons.videocam
                            : Icons.videocam_off,
                        color: Colors.white,
                      ),
                      onPressed: notifier.toggleCamera,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white30),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent,
                        foregroundColor: const Color(0xFF0F2027),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _onJoin,
                      child: const Text(
                        'Join Now',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
