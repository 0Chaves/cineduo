import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

const _alphabet = [
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
  'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
];

class CineHeader extends StatelessWidget {
  final AppColors colors;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChange;
  final String? selectedLetter;
  final ValueChanged<String?> onSelectLetter;
  final StatusMidia? statusFilter;
  final ValueChanged<StatusMidia?> onStatusFilterChange;
  final VoidCallback onOpenFilterModal;
  final VoidCallback onOpenAddModal;
  final AppThemeMode themeMode;
  final VoidCallback onToggleTheme;
  final Map<StatusMidia, int> totalCounts;

  const CineHeader({
    super.key,
    required this.colors,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChange,
    required this.selectedLetter,
    required this.onSelectLetter,
    required this.statusFilter,
    required this.onStatusFilterChange,
    required this.onOpenFilterModal,
    required this.onOpenAddModal,
    required this.themeMode,
    required this.onToggleTheme,
    required this.totalCounts,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.accent.withOpacity(0.2),
                ),
                child: Icon(Icons.favorite, color: colors.accent, size: 18),
              ),
              const SizedBox(width: 10),
              Text('CineDuo',
                  style: AppText.display(color: colors.accent, fontSize: 20, fontWeight: FontWeight.w800)),
              const Spacer(),
              _iconButton(Icons.tune_rounded, onOpenFilterModal),
              const SizedBox(width: 8),
              _iconButton(
                themeMode == AppThemeMode.noir ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                onToggleTheme,
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onOpenAddModal,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: colors.accent, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.add, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceAlt,
              border: Border.all(color: colors.borderStrong),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              onChanged: onSearchChange,
              controller: searchController,
              style: AppText.body(color: colors.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Buscar filmes, séries ou animes...',
                hintStyle: AppText.body(color: colors.textMuted, fontSize: 13),
                prefixIcon: Icon(Icons.search, color: colors.textMuted, size: 18),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close, color: colors.textMuted, size: 16),
                        onPressed: () => onSearchChange(''),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _letterChip('Todos', selectedLetter == null, () => onSelectLetter(null), wide: true),
                const SizedBox(width: 6),
                ..._alphabet.map((letter) {
                  final isSelected = selectedLetter == letter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _letterChip(letter, isSelected, () => onSelectLetter(isSelected ? null : letter)),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statusPillButton('Fila', totalCounts[StatusMidia.fila] ?? 0, StatusMidia.fila),
              const SizedBox(width: 6),
              _statusPillButton('Assistindo', totalCounts[StatusMidia.assistindo] ?? 0, StatusMidia.assistindo),
              const SizedBox(width: 6),
              _statusPillButton('Assistidos', totalCounts[StatusMidia.assistido] ?? 0, StatusMidia.assistido),
              const SizedBox(width: 6),
              _statusPillButton('Desistências', totalCounts[StatusMidia.desistido] ?? 0, StatusMidia.desistido),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.surfaceAlt,
          border: Border.all(color: colors.borderStrong),
        ),
        child: Icon(icon, size: 16, color: colors.textPrimary),
      ),
    );
  }

  Widget _letterChip(String label, bool isSelected, VoidCallback onTap, {bool wide = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: wide ? null : 28,
        padding: wide ? const EdgeInsets.symmetric(horizontal: 12) : EdgeInsets.zero,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : colors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppText.body(
            color: isSelected ? Colors.white : colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _statusPillButton(String label, int count, StatusMidia status) {
    final isSelected = statusFilter == status;
    return Expanded(
      child: InkWell(
        onTap: () => onStatusFilterChange(isSelected ? null : status),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? colors.accent : colors.surfaceAlt,
            border: isSelected ? null : Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            count > 0 ? '$label ($count)' : label,
            textAlign: TextAlign.center,
            style: AppText.body(
              color: isSelected ? Colors.white : colors.textPrimary,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
