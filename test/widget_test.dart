import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:notes/features/home/screens/home.dart';
import 'package:notes/features/home/services/ollama_service.dart';

String _chunk(String text, {bool done = false}) =>
    '${jsonEncode({
      'message': {'role': 'assistant', 'content': text},
      'done': done,
    })}\n';

void main() {
  Future<void> pumpChat(WidgetTester tester, MockClient client) =>
      tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            service: OllamaService(
              baseUrl: 'http://test',
              clientFactory: () => client,
            ),
          ),
        ),
      );

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
  }

  testWidgets('streams replies and sends the conversation history', (
    tester,
  ) async {
    final bodies = <Map<String, dynamic>>[];
    await pumpChat(
      tester,
      MockClient.streaming((request, body) async {
        bodies.add(
          jsonDecode(await body.bytesToString()) as Map<String, dynamic>,
        );
        return http.StreamedResponse(
          Stream.fromIterable([
            utf8.encode(_chunk('Hi ')),
            utf8.encode(_chunk('there 👋')),
            utf8.encode(_chunk('', done: true)),
          ]),
          200,
        );
      }),
    );

    await send(tester, 'Hello');
    expect(find.text('Hi there 👋'), findsOneWidget);

    await send(tester, 'Again');
    final sent = (bodies.last['messages'] as List).skip(1).toList();
    expect(bodies.last['model'], 'gemma3:4b');
    expect(sent, [
      {'role': 'user', 'content': 'Hello'},
      {'role': 'assistant', 'content': 'Hi there 👋'},
      {'role': 'user', 'content': 'Again'},
    ]);
  });

  testWidgets('shows an error when Ollama is unreachable', (tester) async {
    await pumpChat(
      tester,
      MockClient((_) async => throw http.ClientException('refused')),
    );

    await send(tester, 'Hello');
    expect(find.textContaining('Cannot reach Ollama'), findsOneWidget);
    expect(find.byTooltip('Send'), findsOneWidget);
  });

  testWidgets('stop keeps the partial reply', (tester) async {
    final body = StreamController<List<int>>();
    await pumpChat(
      tester,
      MockClient.streaming(
        (_, _) async => http.StreamedResponse(body.stream, 200),
      ),
    );

    await send(tester, 'Hello');
    expect(find.text('Thinking…'), findsOneWidget);
    body.add(utf8.encode(_chunk('Partial')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();

    expect(find.text('Partial'), findsOneWidget);
    expect(find.byTooltip('Send'), findsOneWidget);
  });
}
