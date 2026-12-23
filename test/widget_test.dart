import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes/app.dart';

void main() {
  testWidgets('Lobby shows call buttons', (tester) async {
    dotenv.loadFromString(envString: 'AGORA_APP_ID=test\nAGORA_CHANNEL=demo');
    await tester.pumpWidget(const MyApp());

    expect(find.text('Video call'), findsOneWidget);
    expect(find.text('Audio call'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'demo'), findsOneWidget);
  });

  testWidgets('Empty channel name shows validation error', (tester) async {
    dotenv.loadFromString(envString: 'AGORA_APP_ID=test');
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.widgetWithText(TextFormField, 'Channel name'), '');
    await tester.tap(find.text('Video call'));
    await tester.pump();

    expect(find.text('Enter a channel name'), findsOneWidget);
  });

  testWidgets('UID defaults from AGORA_UID and is validated', (tester) async {
    dotenv.loadFromString(envString: 'AGORA_APP_ID=test\nAGORA_UID=1001');
    await tester.pumpWidget(const MyApp());

    expect(find.widgetWithText(TextFormField, '1001'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Your UID'), '0');
    await tester.tap(find.text('Video call'));
    await tester.pump();

    expect(find.text('Enter a positive number'), findsOneWidget);
  });
}
