// File: lib/features/call/presentation/providers/call_provider.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/providers.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../domain/entities/call_entity.dart';

class CallState {
  final String
  status; // idle, calling, incoming, connecting, connected, declined, ended, failed
  final CallEntity? activeCall;
  final bool isMicEnabled;
  final bool isCameraEnabled;
  final bool isSpeakerEnabled;
  final String? errorMessage;
  final int durationSeconds;

  CallState({
    required this.status,
    this.activeCall,
    this.isMicEnabled = true,
    this.isCameraEnabled = true,
    this.isSpeakerEnabled = true,
    this.errorMessage,
    this.durationSeconds = 0,
  });

  CallState copyWith({
    String? status,
    CallEntity? activeCall,
    bool? isMicEnabled,
    bool? isCameraEnabled,
    bool? isSpeakerEnabled,
    String? errorMessage,
    int? durationSeconds,
  }) {
    return CallState(
      status: status ?? this.status,
      activeCall: activeCall ?? this.activeCall,
      isMicEnabled: isMicEnabled ?? this.isMicEnabled,
      isCameraEnabled: isCameraEnabled ?? this.isCameraEnabled,
      isSpeakerEnabled: isSpeakerEnabled ?? this.isSpeakerEnabled,
      errorMessage: errorMessage ?? this.errorMessage,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }
}

class CallController extends StateNotifier<CallState> {
  final Ref _ref;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  StreamSubscription? _callSubscription;
  StreamSubscription? _incomingSubscription;
  int _addedCallerCandidatesCount = 0;
  int _addedReceiverCandidatesCount = 0;
  bool _remoteDescriptionSet = false;
  bool _isResetting = false;

  CallController(this._ref) : super(CallState(status: 'idle')) {
    _initRenderers();
    _listenForIncoming();
  }

  Future<void> _initRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  void _listenForIncoming() {
    // Listen for incoming calls for the authenticated user
    final initialUser = _ref.read(authControllerProvider).value;
    if (initialUser != null && initialUser.name.isNotEmpty) {
      _startIncomingCallSubscription(initialUser.uid);
    }

    _ref.listen(authControllerProvider, (previous, next) {
      final user = next.value;
      if (user != null && user.name.isNotEmpty) {
        _startIncomingCallSubscription(user.uid);
      } else {
        _incomingSubscription?.cancel();
        _incomingSubscription = null;
      }
    });
  }

  void _startIncomingCallSubscription(String uid) {
    _incomingSubscription?.cancel();
    _incomingSubscription = _ref
        .read(callRepositoryProvider)
        .listenForIncomingCalls(uid)
        .listen((call) {
          if (call != null && state.status == 'idle') {
            state = CallState(status: 'incoming', activeCall: call);
          }
        });
  }

  Future<bool> requestPermissions() async {
    final cameraStatus = await Permission.camera.request();
    final micStatus = await Permission.microphone.request();

    if (cameraStatus.isDenied || micStatus.isDenied) {
      state = state.copyWith(
        errorMessage: 'Camera or Microphone permission denied.',
      );
      return false;
    }
    return true;
  }

  Future<void> startLocalPreview() async {
    try {
      final allowed = await requestPermissions();
      if (!allowed) return;

      if (_localStream != null) {
        await _localStream!.dispose();
      }

      final Map<String, dynamic> mediaConstraints = {
        'audio': true,
        'video': {
          'mandatory': {
            'minWidth': '640',
            'minHeight': '480',
            'minFrameRate': '30',
          },
          'facingMode': 'user',
          'optional': [],
        },
      };

      _localStream = await navigator.mediaDevices.getUserMedia(
        mediaConstraints,
      );
      localRenderer.srcObject = _localStream;

      // Sync local stream with UI state
      _localStream!.getAudioTracks().forEach((track) {
        track.enabled = state.isMicEnabled;
      });
      _localStream!.getVideoTracks().forEach((track) {
        track.enabled = state.isCameraEnabled;
      });
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to start camera preview: $e',
      );
    }
  }

  Future<void> makeCall(String receiverId) async {
    final caller = _ref.read(authControllerProvider).value;
    if (caller == null) return;

    state = state.copyWith(status: 'connecting');

    try {
      if (_localStream == null) {
        await startLocalPreview();
      }

      _peerConnection = await _createPeerConnectionInstance();

      // Add local tracks
      _localStream?.getTracks().forEach((track) {
        _peerConnection?.addTrack(track, _localStream!);
      });

      // Create Offer SDP
      RTCSessionDescription offer = await _peerConnection!.createOffer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 1,
      });
      await _peerConnection!.setLocalDescription(offer);

      // Save call document to Firestore
      final callId = await _ref
          .read(callRepositoryProvider)
          .createCall(
            callerId: caller.uid,
            receiverId: receiverId,
            offer: {'sdp': offer.sdp, 'type': offer.type},
          );

      state = state.copyWith(
        status: 'calling',
        activeCall: CallEntity(
          id: callId,
          callerId: caller.uid,
          receiverId: receiverId,
          status: 'calling',
          offer: {'sdp': offer.sdp, 'type': offer.type},
          callerCandidates: [],
          receiverCandidates: [],
        ),
      );

      _listenToCallDocument(callId, true);
    } catch (e) {
      state = state.copyWith(
        status: 'failed',
        errorMessage: 'Failed to initiate call: $e',
      );
    }
  }

  Future<void> acceptCall() async {
    final call = state.activeCall;
    if (call == null) return;

    state = state.copyWith(status: 'connecting');

    try {
      if (_localStream == null) {
        await startLocalPreview();
      }

      _peerConnection = await _createPeerConnectionInstance();

      // Add local tracks BEFORE setting remote description
      _localStream?.getTracks().forEach((track) {
        _peerConnection?.addTrack(track, _localStream!);
      });

      // Set Remote Description (Offer) - this is the receiver, so remote desc = caller's offer
      _remoteDescriptionSet = true;
      final offerSdp = call.offer?['sdp'] as String;
      final offerType = call.offer?['type'] as String;
      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(offerSdp, offerType),
      );
      print("[WEBRTC_DEBUG] Receiver: Remote offer description set successfully");

      // Create Answer SDP
      RTCSessionDescription answer = await _peerConnection!.createAnswer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 1,
      });
      await _peerConnection!.setLocalDescription(answer);
      print("[WEBRTC_DEBUG] Receiver: Local answer description set");

      // Start listening to call document AFTER remote description is set
      // so ICE candidates can be added immediately
      _listenToCallDocument(call.id, false);

      // Save Answer to Firestore (status becomes 'connecting')
      await _ref.read(callRepositoryProvider).acceptCall(call.id, {
        'sdp': answer.sdp,
        'type': answer.type,
      });
      print("[WEBRTC_DEBUG] Receiver: Answer written to Firestore");

      // Wait for caller to process the answer before setting connected
      await Future.delayed(const Duration(milliseconds: 1000));
      await FirebaseFirestore.instance.collection('calls').doc(call.id).update({
        'status': 'connected',
      });
      print("[WEBRTC_DEBUG] Receiver: Status set to connected in Firestore");
    } catch (e) {
      print("[WEBRTC_DEBUG] ERROR in acceptCall: $e");
      state = state.copyWith(
        status: 'failed',
        errorMessage: 'Failed to accept call: $e',
      );
    }
  }

  Future<void> declineCall() async {
    final call = state.activeCall;
    if (call != null) {
      await _ref.read(callRepositoryProvider).declineCall(call.id);
    }
    _resetCallState('declined');
  }

  Future<void> endCall() async {
    final call = state.activeCall;
    if (call != null) {
      await _ref.read(callRepositoryProvider).endCall(call.id);
    }
    _resetCallState('ended');
  }

  void _listenToCallDocument(String callId, bool isCaller) {
    _callSubscription?.cancel();
    _callSubscription = _ref
        .read(callRepositoryProvider)
        .listenToCall(callId)
        .listen((call) async {
          if (call == null) {
            _resetCallState('ended');
            return;
          }

          state = state.copyWith(activeCall: call);
          print("[WEBRTC_DEBUG] listenToCall state.status: ${state.status}, Firestore status: ${call.status}, remoteDescSet: $_remoteDescriptionSet");

          if (call.status == 'declined') {
            _resetCallState('declined');
          } else if (call.status == 'ended') {
            _resetCallState('ended');
          } else if (call.status == 'failed') {
            _resetCallState('failed');
          } else if (isCaller &&
              call.answer != null &&
              !_remoteDescriptionSet) {
            // CALLER side: set the remote answer description
            print("[WEBRTC_DEBUG] Setting remote description for answer on caller side...");
            _remoteDescriptionSet = true;
            final answerSdp = call.answer?['sdp'] as String;
            final answerType = call.answer?['type'] as String;
            try {
              await _peerConnection?.setRemoteDescription(
                RTCSessionDescription(answerSdp, answerType),
              );
              print("[WEBRTC_DEBUG] Remote answer description set successfully!");
            } catch (e) {
              print("[WEBRTC_DEBUG] ERROR setting remote description: $e");
            }
          }

          // Transition to connected when Firestore says so
          if (call.status == 'connected' && state.status != 'connected') {
            print("[WEBRTC_DEBUG] Transitioning local state to connected!");
            state = state.copyWith(status: 'connected');
            _startDurationTimer();
          }

          // Add remote candidates to peer connection
          // Only add candidates if remote description has been set
          if (!_remoteDescriptionSet && isCaller) {
            print("[WEBRTC_DEBUG] Skipping candidate addition - remote description not set yet (caller)");
            return;
          }
          final remoteCandidates = isCaller
              ? call.receiverCandidates
              : call.callerCandidates;
          final currentCandidatesCount = isCaller
              ? _addedReceiverCandidatesCount
              : _addedCallerCandidatesCount;
          print("[WEBRTC_DEBUG] Remote Candidates count: ${remoteCandidates.length}, Current Added: $currentCandidatesCount");
          if (remoteCandidates.length > currentCandidatesCount) {
            for (
              int i = currentCandidatesCount;
              i < remoteCandidates.length;
              i++
            ) {
              final cand = remoteCandidates[i];
              print("[WEBRTC_DEBUG] Adding remote candidate: ${cand['candidate']}");
              final candidate = RTCIceCandidate(
                cand['candidate'],
                cand['sdpMid'],
                cand['sdpMLineIndex'],
              );
              try {
                await _peerConnection?.addCandidate(candidate);
              } catch (e) {
                print("[WEBRTC_DEBUG] ERROR adding candidate: $e");
              }
            }
            if (isCaller) {
              _addedReceiverCandidatesCount = remoteCandidates.length;
            } else {
              _addedCallerCandidatesCount = remoteCandidates.length;
            }
          }
        });
  }

  Future<RTCPeerConnection> _createPeerConnectionInstance() async {
    final Map<String, dynamic> configuration = {
      'sdpSemantics': 'unified-plan',
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
      ],
    };

    final conn = await createPeerConnection(configuration);

    conn.onIceCandidate = (candidate) {
      print("[WEBRTC_DEBUG] Local ICE candidate found: ${candidate.candidate}");
      final call = state.activeCall;
      if (call != null) {
        final isCaller =
            call.callerId == _ref.read(authControllerProvider).value?.uid;
        print("[WEBRTC_DEBUG] Uploading local candidate for caller: $isCaller");
        _ref.read(callRepositoryProvider).addIceCandidate(call.id, {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        }, isCaller);
      } else {
        print("[WEBRTC_DEBUG] Local candidate found but activeCall is null");
      }
    };

    conn.onTrack = (event) {
      print("[WEBRTC_DEBUG] onTrack callback fired! Streams: ${event.streams.length}, Track kind: ${event.track.kind}");
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        remoteRenderer.srcObject = _remoteStream;
        Helper.setSpeakerphoneOn(state.isSpeakerEnabled);
        state = state
            .copyWith(); // Trigger notifier listener to rebuild active call views
        print("[WEBRTC_DEBUG] Remote stream assigned to remoteRenderer");
      }
    };

    // Fallback stream handler
    conn.onAddStream = (stream) {
      print("[WEBRTC_DEBUG] onAddStream callback fired!");
      _remoteStream = stream;
      remoteRenderer.srcObject = _remoteStream;
      state = state.copyWith(); // Re-trigger state changes
    };

    conn.onConnectionState = (stateVal) {
      print("[WEBRTC_DEBUG] ConnectionState changed to: $stateVal");
      if (stateVal == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        state = state.copyWith(status: 'connected');
        _startDurationTimer();
      } else if (stateVal == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        // Only end on Failed - Disconnected is transient, Closed is from our own close()
        _resetCallState('ended');
      }
    };

    conn.onIceConnectionState = (stateVal) {
      print("[WEBRTC_DEBUG] IceConnectionState changed to: $stateVal");
      if (stateVal == RTCIceConnectionState.RTCIceConnectionStateConnected) {
        state = state.copyWith(status: 'connected');
        _startDurationTimer();
      } else if (stateVal == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        // Only end on Failed - Disconnected is transient, Closed is from our own close()
        _resetCallState('ended');
      }
    };

    conn.onSignalingState = (stateVal) {
      print("[WEBRTC_DEBUG] SignalingState changed to: $stateVal");
    };

    return conn;
  }

  void _startDurationTimer() {
    // Don't restart if timer is already running (multiple callbacks can trigger this)
    if (_durationTimer?.isActive == true) return;
    _durationTimer?.cancel();
    state = state.copyWith(durationSeconds: 0);
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      state = state.copyWith(durationSeconds: state.durationSeconds + 1);
    });
  }

  void toggleMic() {
    final enabled = !state.isMicEnabled;
    state = state.copyWith(isMicEnabled: enabled);
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = enabled;
    });
  }

  void toggleCamera() {
    final enabled = !state.isCameraEnabled;
    state = state.copyWith(isCameraEnabled: enabled);
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = enabled;
    });
  }

  Future<void> flipCamera() async {
    if (_localStream != null) {
      try {
        await Helper.switchCamera(_localStream!.getVideoTracks().first);
      } catch (_) {}
    }
  }

  void toggleSpeaker() {
    final enabled = !state.isSpeakerEnabled;
    state = state.copyWith(isSpeakerEnabled: enabled);
    Helper.setSpeakerphoneOn(enabled);
  }

  Timer? _durationTimer;

  void _resetCallState(String newStatus) {
    // Guard against recursive calls (e.g. close() triggers onConnectionState -> Closed)
    if (_isResetting) return;
    _isResetting = true;

    _durationTimer?.cancel();
    _callSubscription?.cancel();
    _callSubscription = null;
    _addedCallerCandidatesCount = 0;
    _addedReceiverCandidatesCount = 0;
    _remoteDescriptionSet = false;

    // Detach renderers BEFORE closing connection
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;

    // Store references and null out fields before closing
    // to prevent callbacks from accessing stale state
    final pc = _peerConnection;
    final ls = _localStream;
    _peerConnection = null;
    _localStream = null;
    _remoteStream = null;

    // Close/dispose asynchronously to avoid recursive callback issues
    pc?.close();
    ls?.dispose();

    state = state.copyWith(status: newStatus);
    _isResetting = false;
  }

  void resetToIdle() {
    _resetCallState('idle');
    // Re-initialize renderers for the next call session
    _initRenderers();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _callSubscription?.cancel();
    _incomingSubscription?.cancel();
    _peerConnection?.close();
    _localStream?.dispose();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}

final callControllerProvider = StateNotifierProvider<CallController, CallState>(
  (ref) {
    return CallController(ref);
  },
);
