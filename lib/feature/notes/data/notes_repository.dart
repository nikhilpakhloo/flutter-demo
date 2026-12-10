import 'package:notes/core/database/app_database.dart';
import 'package:notes/feature/notes/models/note.dart';
import 'package:sqflite/sqflite.dart';

/// Storage contract for notes. The UI only depends on this, so the
/// SQLite implementation can be swapped (or faked in tests).
abstract interface class NotesRepository {
  Future<List<Note>> getAll();
  Future<void> upsert(Note note);
  Future<void> delete(String id);
}

class SqliteNotesRepository implements NotesRepository {
  SqliteNotesRepository(this._db);

  final Database _db;

  @override
  Future<List<Note>> getAll() async {
    final rows = await _db.query(
      NotesTable.name,
      orderBy: '${NotesTable.updatedAt} DESC',
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> upsert(Note note) async {
    await _db.insert(
      NotesTable.name,
      _toRow(note),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> delete(String id) async {
    await _db.delete(
      NotesTable.name,
      where: '${NotesTable.id} = ?',
      whereArgs: [id],
    );
  }

  static Map<String, Object?> _toRow(Note n) => {
    NotesTable.id: n.id,
    NotesTable.title: n.title,
    NotesTable.content: n.content,
    NotesTable.category: n.category,
    NotesTable.colorIndex: n.colorIndex,
    NotesTable.isPinned: n.isPinned ? 1 : 0,
    NotesTable.createdAt: n.createdAt.millisecondsSinceEpoch,
    NotesTable.updatedAt: n.updatedAt.millisecondsSinceEpoch,
  };

  static Note _fromRow(Map<String, Object?> r) => Note(
    id: r[NotesTable.id]! as String,
    title: r[NotesTable.title] as String? ?? '',
    content: r[NotesTable.content] as String? ?? '',
    category: r[NotesTable.category] as String? ?? noteCategories.first,
    colorIndex: r[NotesTable.colorIndex] as int? ?? 0,
    isPinned: (r[NotesTable.isPinned] as int? ?? 0) == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      r[NotesTable.createdAt]! as int,
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      r[NotesTable.updatedAt]! as int,
    ),
  );
}
