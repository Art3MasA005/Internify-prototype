import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Multi-select chips (skills, categories).
class ChipPicker extends StatelessWidget {
  const ChipPicker({super.key, required this.options, required this.selected, required this.onChanged});

  final List<String> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: [
          for (final option in options)
            FilterChip(
              label: Text(option, style: TextStyle(fontSize: 13, color: selected.contains(option) ? Colors.white : AppColors.text)),
              selected: selected.contains(option),
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: Color(0xFFDCDCEC)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              onSelected: (on) => onChanged(on ? [...selected, option] : selected.where((s) => s != option).toList()),
            ),
        ],
      );
}
