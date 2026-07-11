// File: lib/features/call/presentation/screens/active_call_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../providers/call_provider.dart';
import 'call_ended_screen.dart';
import 'package:connectnow/features/chat/presentation/screens/in_call_chat.dart';
import 'package:connectnow/features/chat/presentation/providers/chat_provider.dart';

class ActiveCallScreen extends ConsumerStatefulWidget {
  const ActiveCallScreen({super.key});

  @override
  ConsumerState<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends ConsumerState<ActiveCallScreen> {
  bool _showChat = false;

  Future<bool?> _showEndCallDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Call?'),
        content: const Text('Are you sure you want to end the active call?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, End'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final callState = ref.watch(callControllerProvider);
    final notifier = ref.read(callControllerProvider.notifier);

    // Watch for call end transitions to navigate to Summary screen
    ref.listen(callControllerProvider, (prev, next) {
      if ((next.status == 'ended' || next.status == 'declined' || next.status == 'failed') &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => CallEndedScreen(
              durationSeconds: prev?.durationSeconds ?? 0,
              targetUserId: prev?.activeCall?.receiverId ?? '',
              status: next.status,
            ),
          ),
        );
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final endCall = await _showEndCallDialog(context);
        if (endCall == true) {
          await notifier.endCall();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Remote Video Stream (Main Background)
          // Show RTCVideoView for both 'connecting' and 'connected' so the
          // renderer is already mounted when onTrack fires with remote frames.
          if (callState.status == 'connected' || callState.status == 'connecting')
            Positioned.fill(
              child: RTCVideoView(
                notifier.remoteRenderer,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
            ),

          // Show connecting overlay on top of the video when not yet connected
          if (callState.status != 'connected')
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: callState.status == 'connecting'
                        ? [Colors.black54, Colors.black26]
                        : [const Color(0xFF0F2027), const Color(0xFF203A43)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        callState.status == 'calling' ? 'Calling...' : 'Connecting...',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Local Preview (PIP Floating View)
          if (callState.isCameraEnabled)
            Positioned(
              top: 48,
              right: 16,
              width: 110,
              height: 160,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24, width: 2),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
                ),
                clipBehavior: Clip.antiAlias,
                child: RTCVideoView(
                  notifier.localRenderer,
                  mirror: true,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            ),

          // In-Call Chat Overlay
          if (_showChat)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.only(top: 80),
                child: InCallChat(
                  onClose: () {
                    setState(() {
                      _showChat = false;
                    });
                  },
                ),
              ),
            ),

          // Bottom Control Actions Bar
          if (!_showChat)
            Positioned(
              left: 16,
            right: 16,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(153),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.withAlpha(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Microphone Toggle
                  IconButton(
                    icon: Icon(
                      callState.isMicEnabled ? Icons.mic : Icons.mic_off,
                      color: callState.isMicEnabled ? Colors.white : Colors.redAccent,
                    ),
                    onPressed: notifier.toggleMic,
                  ),
                  // Camera Enable Toggle
                  IconButton(
                    icon: Icon(
                      callState.isCameraEnabled ? Icons.videocam : Icons.videocam_off,
                      color: callState.isCameraEnabled ? Colors.white : Colors.redAccent,
                    ),
                    onPressed: notifier.toggleCamera,
                  ),
                  // Flip Camera
                  IconButton(
                    icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
                    onPressed: notifier.flipCamera,
                  ),
                  // Speaker Toggle
                  IconButton(
                    icon: Icon(
                      callState.isSpeakerEnabled ? Icons.volume_up : Icons.volume_down,
                      color: callState.isSpeakerEnabled ? Colors.cyanAccent : Colors.white,
                    ),
                    onPressed: notifier.toggleSpeaker,
                  ),
                  // Chat Toggle Button
                  Stack(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: _showChat ? Colors.cyanAccent : Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            _showChat = !_showChat;
                          });
                        },
                      ),
                      if (!_showChat && ref.watch(chatMessagesProvider).value?.isNotEmpty == true)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 10,
                              minHeight: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  // End Call (Red Button)
                  CircleAvatar(
                    backgroundColor: Colors.redAccent,
                    child: IconButton(
                      icon: const Icon(Icons.call_end_rounded, color: Colors.white),
                      onPressed: () async {
                        final endCall = await _showEndCallDialog(context);
                        if (endCall == true) {
                          await notifier.endCall();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
}
