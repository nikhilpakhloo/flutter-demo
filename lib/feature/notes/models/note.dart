/// Categories a note can belong to. "All" is a filter, not a category.
const List<String> noteCategories = ['Personal', 'Work', 'Study', 'Ideas'];

class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    required this.createdAt,
    required this.updatedAt,
    required this.colorIndex,
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String content;
  final String category;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Index into `AppColors.notePalette`.
  final int colorIndex;
  final bool isPinned;

  bool get isEmpty => title.trim().isEmpty && content.trim().isEmpty;

  Note copyWith({
    String? title,
    String? content,
    String? category,
    DateTime? updatedAt,
    int? colorIndex,
    bool? isPinned,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      colorIndex: colorIndex ?? this.colorIndex,
      isPinned: isPinned ?? this.isPinned,
    );
  }
}
