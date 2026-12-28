import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:notes/features/home/models/chat_message.dart';

class OllamaException implements Exception {
  const OllamaException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Talks directly to a local Ollama server; no other backend is needed.
class OllamaService {
  OllamaService({String? baseUrl, http.Client Function()? clientFactory})
    : baseUrl = baseUrl ?? _defaultBaseUrl,
      _clientFactory = clientFactory ?? http.Client.new;

  static const model = 'gemma3:4b';

  static const _systemPrompt =
      'You are Gemma AI, a friendly and concise assistant in a mobile chat '
      'app. Reply in plain text without Markdown formatting.';

  /// Set with `--dart-define=OLLAMA_URL=http://<your-mac-ip>:11434` when
  /// running on a physical phone, where localhost is the phone itself.
  static const _configuredUrl = String.fromEnvironment('OLLAMA_URL');

  static String get _defaultBaseUrl {
    if (_configuredUrl.isNotEmpty) return _configuredUrl;
    // The Android emulator reaches the host machine through 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:11434';
    }
    return 'http://localhost:11434';
  }

  final String baseUrl;
  final http.Client Function() _clientFactory;

  /// Streams the reply piece by piece. Cancel the subscription to stop it.
  Stream<String> chat(List<ChatMessage> history) async* {
    final client = _clientFactory();
    try {
      final request = http.Request('POST', Uri.parse('$baseUrl/api/chat'))
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({
          'model': model,
          'messages': [
            {'role': 'system', 'content': _systemPrompt},
            for (final message in history)
              {
                'role': message.isUser ? 'user' : 'assistant',
                'content': message.text,
              },
          ],
        });

      // Generous, because the first request also loads the model into memory.
      final response = await client
          .send(request)
          .timeout(const Duration(minutes: 2));

      if (response.statusCode == 404) {
        throw const OllamaException(
          'Model $model was not found. Run: ollama pull $model',
        );
      }
      if (response.statusCode != 200) {
        throw OllamaException('Ollama returned error ${response.statusCode}.');
      }

      // Ollama sends one JSON object per line.
      final lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      await for (final line in lines) {
        if (line.trim().isEmpty) continue;
        final data = jsonDecode(line) as Map<String, dynamic>;
        if (data['error'] != null) {
          throw OllamaException('Ollama error: ${data['error']}');
        }
        final content =
            (data['message'] as Map<String, dynamic>?)?['content'] as String?;
        if (content != null && content.isNotEmpty) yield content;
      }
    } on TimeoutException {
      throw OllamaException('Ollama at $baseUrl took too long to respond.');
    } on http.ClientException {
      throw OllamaException(
        'Cannot reach Ollama at $baseUrl. Make sure it is running and '
        'reachable from this device.',
      );
    } finally {
      client.close();
    }
  }
}
