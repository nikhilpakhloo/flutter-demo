import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notes/core/theme/app_colors.dart';
import 'package:notes/feature/notes/data/notes_repository.dart';
import 'package:notes/feature/notes/models/note.dart';
import 'package:sqflite/sqflite.dart';

// ---------------------------------------------------------------------------
// Infrastructure
// ---------------------------------------------------------------------------

/// The opened SQLite database. Overridden in `main()` once it is open, so
/// the rest of the app can use it synchronously.
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => SqliteNotesRepository(ref.watch(databaseProvider)),
);

// ---------------------------------------------------------------------------
// Notes (source of truth)
// ---------------------------------------------------------------------------

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

/// Loads notes from the database and applies every change optimistically:
/// the UI updates immediately, then the change is written to SQLite. If the
/// write fails the list is reloaded from the database.
class NotesNotifier extends AsyncNotifier<List<Note>> {
  NotesRepository get _repo => ref.read(notesRepositoryProvider);

  List<Note> get _current => state.value ?? const [];

  @override
  Future<List<Note>> build() => _repo.getAll();

  Note? byId(String id) {
    for (final n in _current) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// Cycles through the palette so consecutive notes get different colors.
  int nextColorIndex() => _current.length % AppColors.notePalette.length;

  Future<void> upsert(Note note) async {
    final list = [..._current];
    final i = list.indexWhere((n) => n.id == note.id);
    i == -1 ? list.add(note) : list[i] = note;
    state = AsyncData(list);
    await _persist(() => _repo.upsert(note));
  }

  /// Removes the note and returns it (for undo), or null if it didn't exist.
  Future<Note?> delete(String id) async {
    final removed = byId(id);
    if (removed == null) return null;
    state = AsyncData(_current.where((n) => n.id != id).toList());
    await _persist(() => _repo.delete(id));
    return removed;
  }

  Future<void> togglePin(String id) async {
    final note = byId(id);
    if (note != null) await upsert(note.copyWith(isPinned: !note.isPinned));
  }

  Future<void> setColor(String id, int colorIndex) async {
    final note = byId(id);
    if (note != null) await upsert(note.copyWith(colorIndex: colorIndex));
  }

  Future<void> _persist(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      ref.invalidateSelf(); // resync with what's actually stored
      rethrow;
    }
  }
}

// ---------------------------------------------------------------------------
// View state: sort, category filter, search
// ---------------------------------------------------------------------------

enum NoteSort {
  updated('Last edited'),
  created('Date created'),
  title('Title (A–Z)');

  const NoteSort(this.label);
  final String label;
}

final noteSortProvider = NotifierProvider<NoteSortNotifier, NoteSort>(
  NoteSortNotifier.new,
);

class NoteSortNotifier extends Notifier<NoteSort> {
  @override
  NoteSort build() => NoteSort.updated;

  void set(NoteSort sort) => state = sort;
}

const allCategoriesFilter = 'All';

final categoryFilterProvider = NotifierProvider<CategoryFilterNotifier, String>(
  CategoryFilterNotifier.new,
);

class CategoryFilterNotifier extends Notifier<String> {
  @override
  String build() => allCategoriesFilter;

  void set(String category) => state = category;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

/// Notes after applying the category filter, search and sort order.
final visibleNotesProvider = Provider<AsyncValue<List<Note>>>((ref) {
  final notes = ref.watch(notesProvider);
  final category = ref.watch(categoryFilterProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final sort = ref.watch(noteSortProvider);

  return notes.whenData((all) {
    final result = all.where((n) {
      final inCategory =
          category == allCategoriesFilter || n.category == category;
      final matches =
          query.isEmpty ||
          n.title.toLowerCase().contains(query) ||
          n.content.toLowerCase().contains(query);
      return inCategory && matches;
    }).toList();

    result.sort(switch (sort) {
      NoteSort.updated => (a, b) => b.updatedAt.compareTo(a.updatedAt),
      NoteSort.created => (a, b) => b.createdAt.compareTo(a.createdAt),
      NoteSort.title => (a, b) => a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      ),
    });
    return result;
  });
});
