import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

class StatusFilterChips extends StatelessWidget {
  final String? selected;
  final void Function(String?) onSelected;

  const StatusFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const _filters = [
    {'label': 'All', 'value': null},
    {'label': 'Pending', 'value': 'pending'},
    {'label': 'In Progress', 'value': 'inProgress'},
    {'label': 'Completed', 'value': 'completed'},
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final filter = _filters[i];
          final isSelected = selected == filter['value'];
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: FilterChip(
              label: Text(filter['label'] as String),
              selected: isSelected,
              onSelected: (_) => onSelected(filter['value'] as String?),
              backgroundColor: AppTheme.cardWhite,
              selectedColor: AppTheme.lightRed,
              checkmarkColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? AppTheme.primaryRed
                    : AppTheme.textSecondary,
              ),
              side: BorderSide(
                color:
                    isSelected ? AppTheme.primaryRed : AppTheme.divider,
                width: isSelected ? 1.5 : 1,
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        },
      ),
    );
  }
}
