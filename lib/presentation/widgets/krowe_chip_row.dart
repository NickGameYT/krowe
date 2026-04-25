import 'package:flutter/material.dart';

/// Чипы с явным контрастом (не зависят от темы Material — без «белого на белом»).
class KroweChipRow extends StatelessWidget {
  const KroweChipRow({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelect,
  });

  final List<String> values;
  final String selected;
  final ValueChanged<String> onSelect;

  static const Color _selectedBg = Color(0xFFB7B8F7);
  static const Color _unselectedBg = Color(0xFF3B3A4A);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((v) {
        final isSel = selected == v;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onSelect(v),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: isSel ? _selectedBg : _unselectedBg,
                border: Border.all(color: const Color(0x66FFFFFF)),
                boxShadow: isSel
                    ? const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSel) ...[
                    const Icon(Icons.check, size: 16, color: Color(0xFF111827)),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    v,
                    style: TextStyle(
                      color: isSel
                          ? const Color(0xFF111827)
                          : Colors.white.withValues(alpha: 0.95),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
