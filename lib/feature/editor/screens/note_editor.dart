import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notes/core/theme/app_colors.dart';
import 'package:notes/core/utils/date_format.dart';
import 'package:notes/feature/notes/models/note.dart';
import 'package:notes/feature/notes/providers/notes_providers.dart';
import 'package:notes/feature/notes/widgets/color_picker_row.dart';
import 'package:notes/feature/notes/widgets/note_actions.dart';

/// Creates a note when [noteId] is null, otherwise edits it.
///
/// Changes are saved automatically (debounced while typing, and on leave).
/// A note left empty is discarded.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.noteId});

  final String? noteId;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  /// Held directly (not via `ref`) so saving still works while the screen
  /// is being popped/disposed.
  late final NotesNotifier _notes;
  late Note _note;
  late final TextEditingController _title;
  late final TextEditingController _content;
  final _contentFocus = FocusNode();
  Timer? _debounce;
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _notes = ref.read(notesProvider.notifier);
    final existing = widget.noteId == null ? null : _notes.byId(widget.noteId!);
    final now = DateTime.now();
    _note =
        existing ??
        Note(
          id: now.microsecondsSinceEpoch.toString(),
          title: '',
          content: '',
          category: noteCategories.first,
          createdAt: now,
          updatedAt: now,
          colorIndex: _notes.nextColorIndex(),
        );
    _title = TextEditingController(text: _note.title)..addListener(_onTyped);
    _content = TextEditingController(text: _note.content)
      ..addListener(_onTyped);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _content.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _onTyped() {
    setState(() {}); // refresh character count
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _save);
  }

  /// Persists the current draft if it differs from what is stored.
  void _save() {
    _debounce?.cancel();
    if (_deleted) return;

    final stored = _notes.byId(_note.id);
    final draft = _note.copyWith(title: _title.text, content: _content.text);

    if (draft.isEmpty) {
      // An emptied note is removed; a new empty note is never created.
      if (stored != null) _notes.delete(_note.id);
      return;
    }

    final textChanged =
        stored == null ||
        stored.title != draft.title ||
        stored.content != draft.content;
    final metaChanged =
        stored == null ||
        stored.colorIndex != draft.colorIndex ||
        stored.category != draft.category ||
        stored.isPinned != draft.isPinned;
    if (!textChanged && !metaChanged) return;

    _note = textChanged ? draft.copyWith(updatedAt: DateTime.now()) : draft;
    _notes.upsert(_note);
  }

  void _update(Note Function(Note) change) {
    setState(() => _note = change(_note));
    _save();
  }

  Future<void> _delete() async {
    _save(); // flush pending typing so "Undo" restores the latest text
    _deleted = true;
    final stored = _notes.byId(_note.id);
    final navigator = Navigator.of(context);
    if (stored != null) {
      await deleteNoteWithUndo(context, _notes, stored);
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = AppColors.noteColor(_note.colorIndex);
    final chars = _content.text.characters.length;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _save();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: color,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, Color.lerp(color, Colors.black, 0.35)!],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: AppColors.cream,
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              IconButton(
                tooltip: _note.isPinned ? 'Unpin' : 'Pin',
                icon: Icon(
                  _note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                ),
                onPressed: () =>
                    _update((n) => n.copyWith(isPinned: !n.isPinned)),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: _delete,
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    _CategorySelector(
                      selected: _note.category,
                      onSelected: (c) =>
                          _update((n) => n.copyWith(category: c)),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _title,
                      autofocus: widget.noteId == null,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _contentFocus.requestFocus(),
                      maxLines: null,
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.cream,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                      decoration: _bare('Title'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${friendlyDate(_note.updatedAt)}  ·  $chars characters',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.creamMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _content,
                      focusNode: _contentFocus,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      maxLines: null,
                      minLines: 12,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.cream.withValues(alpha: 0.9),
                        height: 1.6,
                      ),
                      decoration: _bare('Start writing…'),
                    ),
                  ],
                ),
              ),
              _ColorBar(
                selected: _note.colorIndex,
                onSelected: (i) => _update((n) => n.copyWith(colorIndex: i)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _bare(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.cream.withValues(alpha: 0.35)),
    border: InputBorder.none,
    isCollapsed: true,
    filled: false,
  );
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in noteCategories)
          GestureDetector(
            onTap: () => onSelected(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: c == selected
                    ? AppColors.cream
                    : Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                c,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c == selected ? AppColors.ink : AppColors.cream,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ColorBar extends StatelessWidget {
  const _ColorBar({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: ColorPickerRow(selected: selected, onSelected: onSelected),
        ),
      ),
    );
  }
}
