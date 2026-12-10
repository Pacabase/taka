import 'package:flutter/material.dart';
import 'package:taka/theme/app_theme.dart';

/// The tags to filter the list by; picking the one picked shows them all.
class const TagFilter({
  super.key,
  required final List<String> tags,
  required final String? selected,
  required final void Function(String? tag) onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final tag in tags)
            _TagChip(
              tag: tag,
              isSelected: tag == selected,
              onTap: () => onPick(tag == selected ? null : tag),
            ),
        ],
      ),
    );
  }
}

class const _TagChip({
  required final String tag,
  required final bool isSelected,
  required final void Function() onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme;
    final radius = BorderRadius.circular(10);

    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: isSelected ? colors.selection : null,
            borderRadius: radius,
            border: Border.all(color: colors.selection),
          ),
          child: Text(
            tag,
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? colors.textBrilliant : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
