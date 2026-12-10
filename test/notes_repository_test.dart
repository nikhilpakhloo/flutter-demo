import 'package:flutter_test/flutter_test.dart';
import 'package:notes/core/database/app_database.dart';
import 'package:notes/feature/notes/data/notes_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fake_notes_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late SqliteNotesRepository repo;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = SqliteNotesRepository(db);
  });

  tearDown(() => db.close());

  test('starts empty', () async {
    expect(await repo.getAll(), isEmpty);
  });

  test('inserts, updates and round-trips every field', () async {
    final note = testNote('1', 'Hello', category: 'Work');
    await repo.upsert(note);
    await repo.upsert(
      note.copyWith(title: 'Hello 2', isPinned: true, colorIndex: 5),
    );

    final all = await repo.getAll();
    expect(all, hasLength(1));
    final saved = all.single;
    expect(saved.title, 'Hello 2');
    expect(saved.content, note.content);
    expect(saved.category, 'Work');
    expect(saved.isPinned, isTrue);
    expect(saved.colorIndex, 5);
    expect(saved.createdAt, note.createdAt);
    expect(saved.updatedAt, note.updatedAt);
  });

  test('deletes', () async {
    await repo.upsert(testNote('1', 'A'));
    await repo.upsert(testNote('2', 'B'));
    await repo.delete('1');
    expect((await repo.getAll()).map((n) => n.id), ['2']);
  });
}
