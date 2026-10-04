import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

Future<void> showFilterModal({
  required BuildContext context,
  required AppColors colors,
  required SortOption currentSort,
  required ValueChanged<SortOption> onApplySort,
  required Set<String> currentGenres,
  required ValueChanged<Set<String>> onApplyGenres,
  required TipoMidia? currentTipo,
  required ValueChanged<TipoMidia?> onApplyTipo,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _FilterModalContent(
      colors: colors,
      currentSort: currentSort,
      onApplySort: onApplySort,
      currentGenres: currentGenres,
      onApplyGenres: onApplyGenres,
      currentTipo: currentTipo,
      onApplyTipo: onApplyTipo,
    ),
  );
}

class _FilterModalContent extends StatefulWidget {
  final AppColors colors;
  final SortOption currentSort;
  final ValueChanged<SortOption> onApplySort;
  final Set<String> currentGenres;
  final ValueChanged<Set<String>> onApplyGenres;
  final TipoMidia? currentTipo;
  final ValueChanged<TipoMidia?> onApplyTipo;

  const _FilterModalContent({
    required this.colors,
    required this.currentSort,
    required this.onApplySort,
    required this.currentGenres,
    required this.onApplyGenres,
    required this.currentTipo,
    required this.onApplyTipo,
  });

  @override
  State<_FilterModalContent> createState() => _FilterModalContentState();
}

class _FilterModalContentState extends State<_FilterModalContent> {
  late SortOption _selectedSort = widget.currentSort;
  late final Set<String> _selectedGenres = {...widget.currentGenres};
  late TipoMidia? _selectedTipo = widget.currentTipo;

  static const _sortOptions = [
    (id: SortOption.alphabetical, label: 'Ordem Alfabética (A-Z)'),
    (id: SortOption.recentWatched, label: 'Data Assistida (Mais Recente)'),
    (id: SortOption.highestRating, label: 'Minha Nota (Mais Alta)'),
    (id: SortOption.recentlyAdded, label: 'Adicionados Recentemente'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: colors.borderStrong, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Filtrar e Organizar',
                      style: AppText.display(color: colors.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('ORDENAR POR',
                  style: AppText.body(
                      color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              const SizedBox(height: 10),
              ..._sortOptions.map((opt) {
                final isChecked = _selectedSort == opt.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() => _selectedSort = opt.id),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: colors.background,
                        border: Border.all(color: isChecked ? colors.accent : colors.border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(opt.label,
                                style: AppText.body(
                                    color: isChecked ? Colors.white : colors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ),
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isChecked ? colors.accent : Colors.transparent,
                              border: Border.all(color: isChecked ? colors.accent : colors.borderStrong),
                            ),
                            child: isChecked ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text('GÊNERO',
                  style: AppText.body(
                      color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: todosOsGeneros.map((genero) {
                  final isSelected = _selectedGenres.contains(genero);
                  return InkWell(
                    onTap: () => setState(() {
                      if (isSelected) {
                        _selectedGenres.remove(genero);
                      } else {
                        _selectedGenres.add(genero);
                      }
                    }),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? colors.accent : colors.surfaceAlt,
                        border: isSelected ? null : Border.all(color: colors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(genero,
                          style: AppText.body(
                              color: isSelected ? Colors.white : colors.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('TIPO',
                  style: AppText.body(
                      color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              const SizedBox(height: 10),
              Row(
                children: TipoMidia.values.map((tipo) {
                  final isSelected = _selectedTipo == tipo;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        onTap: () => setState(() => _selectedTipo = isSelected ? null : tipo),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? colors.accent : colors.surfaceAlt,
                            border: isSelected ? null : Border.all(color: colors.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(tipoMidiaLabel(tipo),
                              textAlign: TextAlign.center,
                              style: AppText.body(
                                  color: isSelected ? Colors.white : colors.textPrimary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    widget.onApplySort(_selectedSort);
                    widget.onApplyGenres(_selectedGenres);
                    widget.onApplyTipo(_selectedTipo);
                    Navigator.of(context).pop();
                  },
                  child: Text('APLICAR FILTROS',
                      style: AppText.body(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
