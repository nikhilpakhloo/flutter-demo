import 'package:flutter/material.dart';
import 'package:notes/core/theme/app_colors.dart';
import 'package:notes/feature/notes/models/note.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notes/feature/notes/providers/notes_providers.dart';
import 'package:notes/feature/notes/widgets/color_picker_row.dart';

/// Deletes [note] and offers an undo snackbar.
Future<void> deleteNoteWithUndo(
  BuildContext context,
  NotesNotifier notes,
  Note note,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final removed = await notes.delete(note.id);
  if (removed == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text('Note deleted'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppColors.cream,
          onPressed: () => notes.upsert(removed),
        ),
      ),
    );
}

/// Long-press bottom sheet: pin, color, delete.
Future<void> showNoteActionsSheet(
  BuildContext context,
  WidgetRef ref,
  Note note,
) {
  final notes = ref.read(notesProvider.notifier);

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return Consumer(
        builder: (context, ref, _) {
          ref.watch(notesProvider); // rebuild when the note changes
          final current = notes.byId(note.id) ?? note;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.title.isEmpty ? 'Untitled' : current.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  ColorPickerRow(
                    selected: current.colorIndex,
                    onSelected: (i) => notes.setColor(note.id, i),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      current.isPinned
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                    ),
                    title: Text(current.isPinned ? 'Unpin' : 'Pin to top'),
                    onTap: () {
                      notes.togglePin(note.id);
                      Navigator.pop(sheetContext);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFE8A09A),
                    ),
                    title: const Text(
                      'Delete',
                      style: TextStyle(color: Color(0xFFE8A09A)),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      deleteNoteWithUndo(context, notes, current);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Bottom sheet for choosing the sort order.
Future<void> showSortSheet(BuildContext context, WidgetRef ref) {
  final current = ref.read(noteSortProvider);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sort by',
              style: Theme.of(sheetContext).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final s in NoteSort.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.label),
                trailing: s == current ? const Icon(Icons.check_rounded) : null,
                onTap: () {
                  ref.read(noteSortProvider.notifier).set(s);
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    ),
  );
}
