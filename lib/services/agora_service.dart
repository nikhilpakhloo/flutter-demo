import 'dart:io' show Platform;

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Callbacks surfaced from the Agora engine to the UI.
class AgoraCallbacks {
  final void Function() onJoinChannelSuccess;
  final void Function(int uid) onUserJoined;
  final void Function(int uid) onUserOffline;
  final void Function(int uid, bool videoOn)? onRemoteVideoChanged;
  final void Function(String message)? onError;
  final void Function(ConnectionStateType state, ConnectionChangedReasonType reason)?
      onConnectionStateChanged;

  const AgoraCallbacks({
    required this.onJoinChannelSuccess,
    required this.onUserJoined,
    required this.onUserOffline,
    this.onRemoteVideoChanged,
    this.onError,
    this.onConnectionStateChanged,
  });
}

class AgoraService {
  RtcEngine? _engine;
  bool _isInitialized = false;
  bool _isDisposing = false;

  bool get isInitialized => _isInitialized;

  RtcEngine get engine {
    final e = _engine;
    if (e == null) throw StateError('Agora is not initialized');
    return e;
  }

  Future<void> _requestPermissions(bool isVideo) async {
    // On iOS, Agora triggers the system camera/mic prompts itself (using the
    // usage descriptions in Info.plist). permission_handler on iOS needs extra
    // Podfile macros, so only use it on Android.
    if (kIsWeb || !Platform.isAndroid) return;

    final results = await [
      Permission.microphone,
      if (isVideo) Permission.camera,
    ].request();

    if (results.values.any((s) => !s.isGranted)) {
      final permanentlyDenied =
          results.values.any((s) => s.isPermanentlyDenied);
      throw AgoraPermissionException(permanentlyDenied: permanentlyDenied);
    }
  }

  Future<void> initialize({
    required String appId,
    required bool isVideo,
    required AgoraCallbacks callbacks,
  }) async {
    if (_isInitialized) return;
    if (appId.isEmpty) {
      throw Exception('AGORA_APP_ID is missing in .env');
    }

    await _requestPermissions(isVideo);

    final engine = createAgoraRtcEngine();
    _engine = engine;

    await engine.initialize(
      RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) =>
            callbacks.onJoinChannelSuccess(),
        onUserJoined: (connection, uid, elapsed) => callbacks.onUserJoined(uid),
        onUserOffline: (connection, uid, reason) =>
            callbacks.onUserOffline(uid),
        onRemoteVideoStateChanged: (connection, uid, state, reason, elapsed) {
          if (state == RemoteVideoState.remoteVideoStateStopped) {
            callbacks.onRemoteVideoChanged?.call(uid, false);
          } else if (state == RemoteVideoState.remoteVideoStateDecoding) {
            callbacks.onRemoteVideoChanged?.call(uid, true);
          }
        },
        onUserMuteVideo: (connection, uid, muted) =>
            callbacks.onRemoteVideoChanged?.call(uid, !muted),
        onConnectionStateChanged: (connection, state, reason) {
          callbacks.onConnectionStateChanged?.call(state, reason);
          if (reason ==
                  ConnectionChangedReasonType.connectionChangedInvalidToken ||
              reason ==
                  ConnectionChangedReasonType.connectionChangedTokenExpired) {
            callbacks.onError?.call(
              'Invalid or expired token. Generate a new temp token for this '
              'channel in the Agora console, or use an App-ID-only project.',
            );
          } else if (reason ==
              ConnectionChangedReasonType.connectionChangedInvalidAppId) {
            callbacks.onError?.call('Invalid Agora App ID.');
          } else if (reason ==
              ConnectionChangedReasonType.connectionChangedInvalidChannelName) {
            callbacks.onError?.call('Invalid channel name.');
          }
        },
        onError: (err, msg) {
          debugPrint('Agora error: $err $msg');
        },
      ),
    );

    await engine.enableAudio();
    await engine.setDefaultAudioRouteToSpeakerphone(isVideo);

    if (isVideo) {
      await engine.enableVideo();
      await engine.startPreview();
    } else {
      await engine.disableVideo();
    }

    _isInitialized = true;
  }

  Future<void> joinChannel({
    required String token,
    required String channelName,
    required int uid,
    required bool isVideo,
  }) async {
    await engine.joinChannel(
      token: token,
      channelId: channelName,
      uid: uid,
      options: ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        publishMicrophoneTrack: true,
        publishCameraTrack: isVideo,
        autoSubscribeAudio: true,
        autoSubscribeVideo: isVideo,
      ),
    );
  }

  Future<void> muteMicrophone(bool muted) =>
      engine.muteLocalAudioStream(muted);

  Future<void> enableCamera(bool enabled) async {
    await engine.muteLocalVideoStream(!enabled);
    await engine.enableLocalVideo(enabled);
  }

  Future<void> switchCamera() => engine.switchCamera();

  Future<void> enableSpeaker(bool enabled) =>
      engine.setEnableSpeakerphone(enabled);

  /// Safe to call multiple times.
  Future<void> dispose() async {
    final engine = _engine;
    if (engine == null || _isDisposing) return;
    _isDisposing = true;
    _engine = null;
    _isInitialized = false;
    try {
      await engine.leaveChannel();
      await engine.stopPreview();
    } catch (e) {
      debugPrint('Agora leave error: $e');
    } finally {
      await engine.release();
      _isDisposing = false;
    }
  }
}

class AgoraPermissionException implements Exception {
  final bool permanentlyDenied;
  const AgoraPermissionException({required this.permanentlyDenied});

  @override
  String toString() => permanentlyDenied
      ? 'Camera/microphone permission permanently denied. Enable it in Settings.'
      : 'Camera/microphone permission is required for calls.';
}
