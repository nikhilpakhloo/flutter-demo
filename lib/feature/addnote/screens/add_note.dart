import 'package:flutter/material.dart';
import 'package:notes/feature/editor/screens/note_editor.dart';

/// Creating a note uses the same editor as editing one.
class AddNoteScreen extends StatelessWidget {
  const AddNoteScreen({super.key});

  @override
  Widget build(BuildContext context) => const NoteEditorScreen();
}
