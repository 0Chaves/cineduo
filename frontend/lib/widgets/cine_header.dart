import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class CineHeader extends StatelessWidget {
  final AppColors colors;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChange;
  final StatusMidia? statusFilter;
  final ValueChanged<StatusMidia?> onStatusFilterChange;
  final VoidCallback onOpenFilterModal;
  final VoidCallback onOpenAddModal;
  final AppThemeMode themeMode;
  final VoidCallback onToggleTheme;
  final int totalNoCatalogo;

  const CineHeader({
    super.key,
    required this.colors,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChange,
    required this.statusFilter,
    required this.onStatusFilterChange,
    required this.onOpenFilterModal,
    required this.onOpenAddModal,
    required this.themeMode,
    required this.onToggleTheme,
    required this.totalNoCatalogo,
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
              // Container(
              //   width: 32,
              //   height: 32,
              //   decoration: BoxDecoration(borderRadius: BorderRadius.circular(9)),
              //   clipBehavior: Clip.antiAlias,
              //   child: Image.asset('lib/assets/images/icon.png', fit: BoxFit.cover),
              // ),
              // const SizedBox(width: 10),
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
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: 'Total de filmes/séries no catálogo: ',
                style: AppText.body(color: colors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text: '$totalNoCatalogo',
                style: AppText.body(color: colors.accent, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statusPillButton('Fila', StatusMidia.fila),
              const SizedBox(width: 6),
              _statusPillButton('Assistindo', StatusMidia.assistindo),
              const SizedBox(width: 6),
              _statusPillButton('Assistidos', StatusMidia.assistido),
              const SizedBox(width: 6),
              _statusPillButton('Desistências', StatusMidia.desistido),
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

  Widget _statusPillButton(String label, StatusMidia status) {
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
            label,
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
