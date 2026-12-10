import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:notes/feature/addnote/screens/add_note.dart';
import 'package:notes/feature/editor/screens/note_editor.dart';
import 'package:notes/feature/home/screens/home.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const newNote = '/add-note';
  static String note(String id) => '/note/$id';
}

class AppRouter {
  static GoRouter create() => GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) =>
            const CupertinoPage(child: HomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.newNote,
        pageBuilder: (context, state) =>
            const CupertinoPage(child: AddNoteScreen()),
      ),
      GoRoute(
        path: '/note/:id',
        pageBuilder: (context, state) => CupertinoPage(
          key: state.pageKey,
          child: NoteEditorScreen(noteId: state.pathParameters['id']),
        ),
      ),
    ],
  );
}
