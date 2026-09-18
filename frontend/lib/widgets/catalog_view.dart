import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'midia_card.dart';

class CatalogView extends StatelessWidget {
  final AppColors colors;
  final List<Midia> filteredMidias;
  final StatusMidia? statusFilter;
  final String searchQuery;
  final ValueChanged<Midia> onSelectMidia;
  final VoidCallback onOpenAddModal;

  const CatalogView({
    super.key,
    required this.colors,
    required this.filteredMidias,
    required this.statusFilter,
    required this.searchQuery,
    required this.onSelectMidia,
    required this.onOpenAddModal,
  });

  /// Cabeçalho da grade: acompanha a aba de status selecionada ("8 na fila",
  /// "3 assistidos", ...) em vez de um rótulo fixo.
  String _tituloSecao() {
    final total = filteredMidias.length;
    switch (statusFilter) {
      case StatusMidia.fila:
        return '$total ${total == 1 ? 'título' : 'títulos'} na fila';
      case StatusMidia.assistindo:
        return '$total ${total == 1 ? 'título' : 'títulos'} assistindo';
      case StatusMidia.assistido:
        return '$total ${total == 1 ? 'título' : 'títulos'} ${total == 1 ? 'assistido' : 'assistidos'}';
      case StatusMidia.desistido:
        return '$total ${total == 1 ? 'título' : 'títulos'} ${total == 1 ? 'desistência' : 'desistências'}';
      case null:
        return '$total ${total == 1 ? 'título' : 'títulos'}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 5 : (width >= 700 ? 4 : (width >= 420 ? 3 : 2));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Text(
              _tituloSecao(),
              style: AppText.display(color: colors.textPrimary, fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        if (filteredMidias.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.border),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent.withOpacity(0.15)),
                      child: Icon(Icons.movie_creation_outlined, color: colors.accent, size: 30),
                    ),
                    const SizedBox(height: 14),
                    Text('Nenhum título encontrado',
                        style: AppText.display(color: colors.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      searchQuery.isNotEmpty
                          ? 'Nenhum resultado para "$searchQuery". Tente outro termo ou adicione este título!'
                          : 'Nenhum título com esses filtros na sua lista.',
                      textAlign: TextAlign.center,
                      style: AppText.body(color: colors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: onOpenAddModal,
                      style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      icon: const Icon(Icons.add, size: 16, color: Colors.white),
                      label: Text('Adicionar Título Agora',
                          style: AppText.body(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 2 / 3.25,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final midia = filteredMidias[index];
                  return MidiaCard(
                    midia: midia,
                    colors: colors,
                    onTap: () => onSelectMidia(midia),
                  );
                },
                childCount: filteredMidias.length,
              ),
            ),
          ),
      ],
    );
  }
}
