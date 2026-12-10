import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the app's SQLite database and owns its schema.
///
/// Bump [_version] and add a step to [_onUpgrade] for every schema change.
abstract final class AppDatabase {
  static const _fileName = 'notes.db';
  static const _version = 1;

  /// [factory] and [path] are overridable for tests (e.g. sqflite ffi with
  /// `inMemoryDatabasePath`).
  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath =
        path ?? p.join(await dbFactory.getDatabasesPath(), _fileName);

    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${NotesTable.name} (
        ${NotesTable.id}         TEXT PRIMARY KEY,
        ${NotesTable.title}      TEXT NOT NULL DEFAULT '',
        ${NotesTable.content}    TEXT NOT NULL DEFAULT '',
        ${NotesTable.category}   TEXT NOT NULL,
        ${NotesTable.colorIndex} INTEGER NOT NULL DEFAULT 0,
        ${NotesTable.isPinned}   INTEGER NOT NULL DEFAULT 0,
        ${NotesTable.createdAt}  INTEGER NOT NULL,
        ${NotesTable.updatedAt}  INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_notes_updated_at '
      'ON ${NotesTable.name}(${NotesTable.updatedAt} DESC)',
    );
  }

  static Future<void> _onUpgrade(Database db, int from, int to) async {
    // Future migrations go here, e.g.:
    // if (from < 2) await db.execute('ALTER TABLE notes ADD COLUMN ...');
  }
}

/// Table and column names for the notes table.
abstract final class NotesTable {
  static const name = 'notes';
  static const id = 'id';
  static const title = 'title';
  static const content = 'content';
  static const category = 'category';
  static const colorIndex = 'color_index';
  static const isPinned = 'is_pinned';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';
}
