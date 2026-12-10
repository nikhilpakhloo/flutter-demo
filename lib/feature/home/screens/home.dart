import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:notes/core/routes/app_router.dart';
import 'package:notes/core/theme/app_colors.dart';
import 'package:notes/feature/home/widgets/notes_card.dart';
import 'package:notes/feature/notes/models/note.dart';
import 'package:notes/feature/notes/providers/notes_providers.dart';
import 'package:notes/feature/notes/widgets/note_actions.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _filters = [allCategoriesFilter, ...noteCategories];

  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(searchQueryProvider))
      ..addListener(
        () => ref.read(searchQueryProvider.notifier).set(_search.text),
      );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Note note) => context.push(AppRoutes.note(note.id));
  void _create() => context.push(AppRoutes.newNote);
  void _showActions(Note note) => showNoteActionsSheet(context, ref, note);

  @override
  Widget build(BuildContext context) {
    final noteCount = ref.watch(
      notesProvider.select((s) => s.value?.length ?? 0),
    );
    final visible = ref.watch(visibleNotesProvider);
    final category = ref.watch(categoryFilterProvider);
    final hasNotes = noteCount > 0;

    // When the last note goes away, reset search/filter so the next new note
    // isn't hidden behind a stale filter once the controls reappear.
    ref.listen(notesProvider.select((s) => s.value?.length ?? 0), (prev, next) {
      if (next == 0 && (prev ?? 0) > 0) {
        _search.clear();
        ref.read(categoryFilterProvider.notifier).set(allCategoriesFilter);
      }
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: _Header(
                  noteCount: noteCount,
                  onSortTap: hasNotes
                      ? () => showSortSheet(context, ref)
                      : null,
                ),
              ),
              if (hasNotes) ...[
                SliverToBoxAdapter(child: _SearchBar(controller: _search)),
                SliverToBoxAdapter(
                  child: _CategoryChips(
                    categories: _filters,
                    selected: category,
                    onSelected: ref.read(categoryFilterProvider.notifier).set,
                  ),
                ),
              ],
              ...switch (visible) {
                AsyncData(:final value) when value.isEmpty => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: noteCount > 0
                        ? const _EmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No notes found',
                            subtitle: 'Try another word or category',
                          )
                        : const _EmptyState(
                            icon: Icons.edit_note_rounded,
                            title: 'No notes yet',
                            subtitle: 'Tap “New note” to write your first one',
                          ),
                  ),
                ],
                AsyncData(:final value) => [_notesSliver(value)],
                AsyncError(:final error) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Couldn’t load notes',
                      subtitle: '$error',
                      action: TextButton(
                        onPressed: () => ref.invalidate(notesProvider),
                        child: const Text('Retry'),
                      ),
                    ),
                  ),
                ],
                _ => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.ink,
        elevation: 4,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New note',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _notesSliver(List<Note> notes) {
    final pinned = notes.where((n) => n.isPinned).toList();
    final others = notes.where((n) => !n.isPinned).toList();

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pinned.isNotEmpty) ...[
              const _SectionLabel('Pinned'),
              _MasonryGrid(
                notes: pinned,
                onTap: _open,
                onLongPress: _showActions,
              ),
              if (others.isNotEmpty) const _SectionLabel('Others'),
            ],
            _MasonryGrid(
              notes: others,
              onTap: _open,
              onLongPress: _showActions,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.noteCount, this.onSortTap});

  final int noteCount;

  /// Null hides the sort button (e.g. when there are no notes).
  final VoidCallback? onSortTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Notes',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  noteCount == 1 ? '1 note' : '$noteCount notes',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          if (onSortTap != null)
            IconButton.filledTonal(
              tooltip: 'Sort',
              onPressed: onSortTap,
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                foregroundColor: onSurface,
              ),
              icon: const Icon(Icons.swap_vert_rounded),
            ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search notes',
          hintStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.4)),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: scheme.onSurface.withValues(alpha: 0.5),
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: controller.clear,
                ),
          filled: true,
          fillColor: scheme.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final category = categories[i];
          final isSelected = category == selected;

          return GestureDetector(
            onTap: () => onSelected(category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.cream
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                category,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? AppColors.ink
                      : scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 0, 12),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

/// Two-column staggered layout: each card takes its natural height and is
/// placed in alternating columns, giving the Pinterest/Keep-style look
/// without an extra package.
class _MasonryGrid extends StatelessWidget {
  const _MasonryGrid({
    required this.notes,
    required this.onTap,
    required this.onLongPress,
  });

  final List<Note> notes;
  final ValueChanged<Note> onTap;
  final ValueChanged<Note> onLongPress;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final left = <Widget>[];
    final right = <Widget>[];

    for (var i = 0; i < notes.length; i++) {
      final note = notes[i];
      final card = Padding(
        padding: const EdgeInsets.only(bottom: _gap),
        child: NotesCard(
          key: ValueKey(note.id),
          note: note,
          onTap: () => onTap(note),
          onLongPress: () => onLongPress(note),
        ),
      );
      (i.isEven ? left : right).add(card);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: left)),
        const SizedBox(width: _gap),
        Expanded(child: Column(children: right)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: onSurface.withValues(alpha: 0.35)),
          const SizedBox(height: 12),
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: onSurface.withValues(alpha: 0.8),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: onSurface.withValues(alpha: 0.5),
            ),
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}
