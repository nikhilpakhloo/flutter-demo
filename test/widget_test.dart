import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes/app.dart';
import 'package:notes/feature/notes/providers/notes_providers.dart';

import 'support/fake_notes_repository.dart';

Future<FakeNotesRepository> _pumpApp(
  WidgetTester tester, [
  FakeNotesRepository? repo,
]) async {
  // Tall phone-sized viewport so every note is on screen.
  tester.view.physicalSize = const Size(1170, 4000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  repo ??= FakeNotesRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [notesRepositoryProvider.overrideWithValue(repo)],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('starts with an empty state (no dummy data)', (tester) async {
    await _pumpApp(tester);
    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.text('0 notes'), findsOneWidget);
    // No search, filters or sort until there is something to search.
    expect(find.byType(TextField), findsNothing);
    expect(find.text('All'), findsNothing);
    expect(find.byTooltip('Sort'), findsNothing);
  });

  testWidgets('deleting the last note hides controls and resets filters', (
    tester,
  ) async {
    await _pumpApp(tester, FakeNotesRepository([testNote('1', 'Only one')]));
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.text('Work').first); // filter that hides nothing yet
    await tester.tap(find.text('All'));
    await tester.enterText(find.byType(TextField), 'Only');
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Only one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // A new note must be visible (search was cleared, not left as "Only").
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Fresh');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Fresh'), findsOneWidget);
    expect(find.text('No notes found'), findsNothing);
  });

  testWidgets('filters by category and search', (tester) async {
    await _pumpApp(
      tester,
      FakeNotesRepository([
        testNote('1', 'Groceries'),
        testNote('2', 'Sprint plan', category: 'Work'),
      ]),
    );

    await tester.tap(find.text('Work').first);
    await tester.pumpAndSettle();
    expect(find.text('Sprint plan'), findsOneWidget);
    expect(find.text('Groceries'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No notes found'), findsOneWidget);
  });

  testWidgets('creates a note and saves it to the repository', (tester) async {
    final repo = await _pumpApp(tester);

    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Groceries');
    await tester.enterText(find.byType(TextField).last, 'Milk, eggs');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(repo.stored.single.content, 'Milk, eggs');
  });

  testWidgets('an empty new note is discarded', (tester) async {
    final repo = await _pumpApp(tester);

    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(repo.stored, isEmpty);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('edits, deletes and undoes', (tester) async {
    final repo = await _pumpApp(
      tester,
      FakeNotesRepository([testNote('1', 'Riverpod')]),
    );

    await tester.tap(find.text('Riverpod'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Riverpod 3');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Riverpod 3'), findsOneWidget);
    expect(repo.stored.single.title, 'Riverpod 3');

    await tester.tap(find.text('Riverpod 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(repo.stored, isEmpty);
    expect(find.text('Riverpod 3'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(repo.stored.single.title, 'Riverpod 3');
    expect(find.text('Riverpod 3'), findsOneWidget);
  });

  testWidgets('pin from long-press menu moves note to Pinned', (tester) async {
    final repo = await _pumpApp(
      tester,
      FakeNotesRepository([testNote('1', 'Ideas list')]),
    );

    await tester.longPress(find.text('Ideas list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin to top'));
    await tester.pumpAndSettle();

    expect(find.text('PINNED'), findsOneWidget);
    expect(repo.stored.single.isPinned, isTrue);
  });
}
