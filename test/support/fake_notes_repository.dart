import 'package:notes/feature/notes/data/notes_repository.dart';
import 'package:notes/feature/notes/models/note.dart';

/// In-memory repository for widget tests.
class FakeNotesRepository implements NotesRepository {
  FakeNotesRepository([List<Note> initial = const []])
    : _notes = {for (final n in initial) n.id: n};

  final Map<String, Note> _notes;

  List<Note> get stored => _notes.values.toList();

  @override
  Future<List<Note>> getAll() async => stored;

  @override
  Future<void> upsert(Note note) async => _notes[note.id] = note;

  @override
  Future<void> delete(String id) async => _notes.remove(id);
}

Note testNote(String id, String title, {String category = 'Personal'}) {
  final date = DateTime(2026, 12, 1);
  return Note(
    id: id,
    title: title,
    content: '$title content',
    category: category,
    createdAt: date,
    updatedAt: date,
    colorIndex: 0,
  );
}
