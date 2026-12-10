import 'package:flutter/material.dart';
import 'package:notes/core/theme/app_colors.dart';

/// Horizontal row of selectable note colors.
class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AppColors.notePalette.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final isSelected = i == selected;
          return Semantics(
            button: true,
            selected: isSelected,
            label: 'Color ${i + 1}',
            child: GestureDetector(
              onTap: () => onSelected(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.notePalette[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.cream
                        : Colors.white.withValues(alpha: 0.12),
                    width: isSelected ? 2.5 : 1,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: AppColors.cream,
                      )
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}
