import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:notes/core/config/env_config.dart';
import 'package:notes/features/call/screens/call_screen.dart';

/// Lobby screen: pick a channel and start an audio or video call.
///
/// Without a backend, both devices must enter the same channel name.
/// If the Agora project uses a temp token, the channel must match the one
/// the token was generated for (AGORA_CHANNEL in .env).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _channelController =
      TextEditingController(text: EnvConfig.agoraDefaultChannel);

  /// Each device needs its own uid. Defaults to AGORA_UID from .env, or a
  /// random number so two devices don't collide.
  late final _uidController = TextEditingController(
    text: (EnvConfig.agoraUid != 0
            ? EnvConfig.agoraUid
            : 1000 + Random().nextInt(90000))
        .toString(),
  );

  @override
  void dispose() {
    _channelController.dispose();
    _uidController.dispose();
    super.dispose();
  }

  void _startCall({required bool isVideo}) {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final channel = _channelController.text.trim();
    final uid = int.parse(_uidController.text.trim());
    final token = EnvConfig.agoraTokenForUid(uid);

    if (token.isNotEmpty && channel != EnvConfig.agoraDefaultChannel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'The temp token only works for channel '
            '"${EnvConfig.agoraDefaultChannel}".',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          channelName: channel,
          token: token,
          uid: uid,
          isVideo: isVideo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appIdMissing = EnvConfig.agoraAppId.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Calls')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.video_call_rounded,
                        size: 80, color: theme.colorScheme.primary),
                    const SizedBox(height: 16),
                    Text(
                      'Join a call',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter the same channel name on two devices to connect.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (appIdMissing) ...[
                      const SizedBox(height: 16),
                      Card(
                        color: theme.colorScheme.errorContainer,
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('AGORA_APP_ID is missing from .env'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _channelController,
                      decoration: const InputDecoration(
                        labelText: 'Channel name',
                        prefixIcon: Icon(Icons.tag),
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.done,
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Enter a channel name';
                        if (value.length > 64) return 'Max 64 characters';
                        if (!RegExp(r'^[a-zA-Z0-9 !#$%&()+\-:;<=.>?@\[\]^_{|}~,]+$')
                            .hasMatch(value)) {
                          return 'Contains unsupported characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _uidController,
                      decoration: const InputDecoration(
                        labelText: 'Your UID',
                        helperText:
                            'Must be different on each device and match the '
                            'token (a token made with uid 0 works for any UID).',
                        helperMaxLines: 3,
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        final uid = int.tryParse(v?.trim() ?? '');
                        if (uid == null || uid <= 0) return 'Enter a positive number';
                        if (uid > 4294967295) return 'Max 4294967295';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed:
                          appIdMissing ? null : () => _startCall(isVideo: true),
                      icon: const Icon(Icons.videocam),
                      label: const Text('Video call'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed:
                          appIdMissing ? null : () => _startCall(isVideo: false),
                      icon: const Icon(Icons.call),
                      label: const Text('Audio call'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
