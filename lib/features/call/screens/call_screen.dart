import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:notes/core/config/env_config.dart';
import 'package:notes/services/agora_service.dart';
import 'package:permission_handler/permission_handler.dart';

class CallScreen extends StatefulWidget {
  final String channelName;
  final String token;
  final int uid;
  final bool isVideo;

  const CallScreen({
    super.key,
    required this.channelName,
    required this.token,
    this.uid = 0, // 0 = let Agora assign a uid
    this.isVideo = true,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final AgoraService _agora = AgoraService();

  int? _remoteUid;
  bool _remoteVideoOn = true;

  bool _isJoined = false;
  bool _isInitializing = true;
  bool _isEnding = false;
  String? _error;

  bool _isMuted = false;
  late bool _isCameraEnabled = widget.isVideo;
  late bool _isSpeakerEnabled = widget.isVideo;
  bool _swapViews = false;

  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _startCall();
  }

  Future<void> _startCall() async {
    setState(() {
      _isInitializing = true;
      _error = null;
    });
    try {
      await _agora.initialize(
        appId: EnvConfig.agoraAppId,
        isVideo: widget.isVideo,
        callbacks: AgoraCallbacks(
          onJoinChannelSuccess: () => _update(() => _isJoined = true),
          onUserJoined: (uid) {
            _update(() {
              _remoteUid = uid;
              _remoteVideoOn = true;
            });
            _startTimer();
          },
          onUserOffline: (uid) {
            if (_remoteUid != uid) return;
            _update(() {
              _remoteUid = null;
              _swapViews = false;
              _controlsVisible = true;
            });
            _hideTimer?.cancel();
            _stopTimer();
            _showSnack('The other user left the call');
          },
          onRemoteVideoChanged: (uid, on) {
            if (uid == _remoteUid) _update(() => _remoteVideoOn = on);
          },
          onError: (message) => _update(() => _error = message),
        ),
      );

      await _agora.joinChannel(
        token: widget.token,
        channelName: widget.channelName,
        uid: widget.uid,
        isVideo: widget.isVideo,
      );
    } catch (e) {
      debugPrint('Call initialization error: $e');
      await _agora.dispose();
      _update(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      _update(() => _isInitializing = false);
    }
  }

  void _update(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _startTimer() {
    _timer?.cancel();
    _elapsed = Duration.zero;
    _controlsVisible = true;
    _scheduleHideControls();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _update(() => _elapsed += const Duration(seconds: 1));
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _toggleMute() async {
    if (!_agora.isInitialized) return;
    final value = !_isMuted;
    await _agora.muteMicrophone(value);
    _update(() => _isMuted = value);
  }

  Future<void> _toggleCamera() async {
    if (!_agora.isInitialized) return;
    final value = !_isCameraEnabled;
    await _agora.enableCamera(value);
    _update(() => _isCameraEnabled = value);
  }

  Future<void> _toggleSpeaker() async {
    if (!_agora.isInitialized) return;
    final value = !_isSpeakerEnabled;
    await _agora.enableSpeaker(value);
    _update(() => _isSpeakerEnabled = value);
  }

  Future<void> _switchCamera() async {
    if (!_agora.isInitialized) return;
    await _agora.switchCamera();
  }

  Future<void> _endCall() async {
    if (_isEnding) return;
    _isEnding = true;
    _stopTimer();
    await _agora.dispose();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _stopTimer();
    _hideTimer?.cancel();
    _agora.dispose();
    super.dispose();
  }

  // ---------- Controls visibility (tap to show / auto-hide) ----------

  bool _controlsVisible = true;
  Timer? _hideTimer;

  /// Auto-hide only makes sense once the video call is connected.
  bool get _canAutoHide =>
      widget.isVideo && _remoteUid != null && _error == null;

  void _scheduleHideControls() {
    _hideTimer?.cancel();
    if (!_canAutoHide) return;
    _hideTimer = Timer(const Duration(seconds: 5), () {
      _update(() => _controlsVisible = false);
    });
  }

  void _onScreenTap() {
    if (!_canAutoHide) return;
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHideControls();
  }

  /// Any button press keeps the controls on screen a bit longer.
  VoidCallback _withKeepAlive(VoidCallback action) => () {
        action();
        _scheduleHideControls();
      };

  // ---------- Self-view (picture-in-picture) position ----------

  static const _pipSize = Size(110, 165);
  static const _pipMargin = 16.0;
  Alignment _pipCorner = Alignment.bottomRight;
  Offset? _pipDragPos; // top-left while the user is dragging

  Offset _pipCornerOffset(Size screen, EdgeInsets safe) {
    final topInset = safe.top + (_controlsVisible ? 72 : _pipMargin);
    final bottomInset = safe.bottom + (_controlsVisible ? 120 : _pipMargin);
    final left = _pipCorner.x < 0
        ? _pipMargin
        : screen.width - _pipSize.width - _pipMargin;
    final top = _pipCorner.y < 0
        ? topInset
        : screen.height - _pipSize.height - bottomInset;
    return Offset(left, top);
  }

  void _snapPip(Size screen) {
    final pos = _pipDragPos;
    if (pos == null) return;
    final center = pos + Offset(_pipSize.width / 2, _pipSize.height / 2);
    setState(() {
      _pipCorner = Alignment(
        center.dx < screen.width / 2 ? -1 : 1,
        center.dy < screen.height / 2 ? -1 : 1,
      );
      _pipDragPos = null;
    });
  }

  // ---------- UI ----------

  String get _durationText {
    final m = _elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = _elapsed.inHours;
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  String get _statusText {
    if (_error != null) return 'Call failed';
    if (_isInitializing) return 'Connecting…';
    if (!_isJoined) return 'Joining…';
    if (_remoteUid == null) return 'Calling…';
    return _durationText;
  }

  String get _peerName =>
      _remoteUid != null ? 'User $_remoteUid' : widget.channelName;

  Widget _avatar({double radius = 48}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.white24,
      child: Text(
        _peerName.characters.first.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _remoteVideo() {
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: _agora.engine,
        canvas: VideoCanvas(
          uid: _remoteUid,
          renderMode: RenderModeType.renderModeHidden,
        ),
        connection: RtcConnection(channelId: widget.channelName),
      ),
    );
  }

  Widget _localVideo() {
    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: _agora.engine,
        canvas: const VideoCanvas(
          uid: 0,
          renderMode: RenderModeType.renderModeHidden,
        ),
      ),
    );
  }

  /// Remote feed, or an avatar when their camera is off.
  Widget _remoteView({bool small = false}) {
    if (!_remoteVideoOn) {
      return ColoredBox(
        color: const Color(0xFF1F2C34),
        child: Center(
          child: small
              ? const Icon(Icons.videocam_off, color: Colors.white70)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _avatar(radius: 56),
                    const SizedBox(height: 16),
                    const Text('Camera off',
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
        ),
      );
    }
    return _remoteVideo();
  }

  /// Your own camera, or a placeholder when it is off.
  Widget _localView({bool small = false}) {
    if (!_isCameraEnabled) {
      return ColoredBox(
        color: const Color(0xFF1F2C34),
        child: Center(
          child: Icon(Icons.videocam_off,
              color: Colors.white70, size: small ? 24 : 48),
        ),
      );
    }
    return _localVideo();
  }

  /// Full-screen view + draggable self-view, like a 1:1 messenger call.
  Widget _videoLayout() {
    if (!_agora.isInitialized) {
      return const ColoredBox(color: Color(0xFF0B141A));
    }

    // Not connected yet: your own preview fills the screen behind "Calling…".
    if (_remoteUid == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          _localView(),
          const ColoredBox(color: Colors.black38),
        ],
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final screen = constraints.biggest;
      final safe = MediaQuery.paddingOf(context);
      final pos = _pipDragPos ?? _pipCornerOffset(screen, safe);

      return Stack(
        children: [
          Positioned.fill(
            child: _swapViews ? _localView() : _remoteView(),
          ),
          AnimatedPositioned(
            duration: _pipDragPos != null
                ? Duration.zero
                : const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            left: pos.dx,
            top: pos.dy,
            width: _pipSize.width,
            height: _pipSize.height,
            child: GestureDetector(
              onTap: () => setState(() => _swapViews = !_swapViews),
              onPanStart: (_) => setState(() => _pipDragPos = pos),
              onPanUpdate: (d) => setState(() {
                final p = (_pipDragPos ?? pos) + d.delta;
                _pipDragPos = Offset(
                  p.dx.clamp(0, screen.width - _pipSize.width),
                  p.dy.clamp(0, screen.height - _pipSize.height),
                );
              }),
              onPanEnd: (_) => _snapPip(screen),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 12),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _swapViews
                      ? _remoteView(small: true)
                      : _localView(small: true),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _audioLayout() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1F2C34), Color(0xFF0B141A)],
        ),
      ),
      child: SizedBox.expand(),
    );
  }

  /// Name, status/timer and (before connect / audio) the big avatar.
  Widget _header() {
    final showBigAvatar = !widget.isVideo || _remoteUid == null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'End call',
                onPressed: _endCall,
                icon: const Icon(Icons.keyboard_arrow_down,
                    color: Colors.white, size: 30),
              ),
              const Spacer(),
              Icon(
                widget.isVideo ? Icons.videocam : Icons.call,
                color: Colors.white70,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                widget.isVideo ? 'Video call' : 'Voice call',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const Spacer(),
              const SizedBox(width: 48),
            ],
          ),
        ),
        SizedBox(height: showBigAvatar ? 40 : 4),
        if (showBigAvatar) ...[
          _avatar(radius: 52),
          const SizedBox(height: 16),
        ],
        Text(
          _peerName,
          style: TextStyle(
            color: Colors.white,
            fontSize: showBigAvatar ? 26 : 20,
            fontWeight: FontWeight.w500,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _statusText,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
            fontFeatures: [FontFeature.tabularFigures()],
            shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
          ),
        ),
      ],
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
    bool active = false,
    Color? background,
    double size = 56,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background ?? (active ? Colors.white : Colors.white24),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _withKeepAlive(onPressed),
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              icon,
              size: size * 0.46,
              color: active ? Colors.black87 : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _controlBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xE61F2C34),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (widget.isVideo)
            _roundButton(
              tooltip: 'Switch camera',
              icon: Icons.flip_camera_ios_outlined,
              onPressed: _switchCamera,
            )
          else
            _roundButton(
              tooltip: _isSpeakerEnabled ? 'Speaker on' : 'Speaker off',
              icon: _isSpeakerEnabled ? Icons.volume_up : Icons.volume_down,
              active: _isSpeakerEnabled,
              onPressed: _toggleSpeaker,
            ),
          if (widget.isVideo)
            _roundButton(
              tooltip:
                  _isCameraEnabled ? 'Turn camera off' : 'Turn camera on',
              icon: _isCameraEnabled
                  ? Icons.videocam_outlined
                  : Icons.videocam_off_outlined,
              active: !_isCameraEnabled,
              onPressed: _toggleCamera,
            ),
          _roundButton(
            tooltip: _isMuted ? 'Unmute' : 'Mute',
            icon: _isMuted ? Icons.mic_off : Icons.mic_none,
            active: _isMuted,
            onPressed: _toggleMute,
          ),
          _roundButton(
            tooltip: 'End call',
            icon: Icons.call_end,
            background: const Color(0xFFE53935),
            onPressed: _endCall,
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    final permanentlyDenied = _error?.contains('permanently') ?? false;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 56),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              children: [
                if (permanentlyDenied)
                  FilledButton(
                    onPressed: openAppSettings,
                    child: const Text('Open settings'),
                  )
                else
                  FilledButton(
                    onPressed: _startCall,
                    child: const Text('Retry'),
                  ),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Back'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showControls = _controlsVisible || !_canAutoHide;
    const fade = Duration(milliseconds: 200);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _endCall();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B141A),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _onScreenTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: widget.isVideo ? _videoLayout() : _audioLayout(),
              ),

              // Top gradient + header (fades with controls once connected).
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  ignoring: !showControls,
                  child: AnimatedOpacity(
                    opacity: showControls ? 1 : 0,
                    duration: fade,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: _header(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (_isInitializing)
                const Center(
                    child: CircularProgressIndicator(color: Colors.white)),

              if (_error != null)
                Positioned.fill(
                  child: ColoredBox(color: Colors.black87, child: _errorView()),
                ),

              if (_error == null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    ignoring: !showControls,
                    child: AnimatedSlide(
                      offset: showControls ? Offset.zero : const Offset(0, 1),
                      duration: fade,
                      child: AnimatedOpacity(
                        opacity: showControls ? 1 : 0,
                        duration: fade,
                        child: SafeArea(top: false, child: _controlBar()),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
