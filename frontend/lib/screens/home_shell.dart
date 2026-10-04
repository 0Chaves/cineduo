import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/midia.dart';
import '../models/usuario.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/account_view.dart';
import '../widgets/activities_view.dart';
import '../widgets/add_midia_modal.dart';
import '../widgets/bottom_navigation.dart';
import '../widgets/catalog_view.dart';
import '../widgets/cine_header.dart';
import '../widgets/filter_modal.dart';
import '../widgets/our_stories_view.dart';
import 'midia_detail_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final colors = AppColors.of(app.themeMode);
    final usuarioAtual = app.usuarioAtual!;

    final showHeader = app.activeTab != ActiveTab.perfil &&
        app.activeTab != ActiveTab.historias &&
        app.activeTab != ActiveTab.atividades;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                if (showHeader)
                  CineHeader(
                    colors: colors,
                    searchController: _searchController,
                    searchQuery: app.searchQuery,
                    onSearchChange: (v) => context.read<AppState>().setSearchQuery(v),
                    statusFilter: app.statusFilter,
                    onStatusFilterChange: (s) => context.read<AppState>().setStatusFilter(s),
                    onOpenFilterModal: () => _openFilterModal(context, app, colors),
                    onOpenAddModal: () => _openAddModal(context, colors),
                    themeMode: app.themeMode,
                    onToggleTheme: () => context.read<AppState>().toggleTheme(),
                    totalNoCatalogo: app.midias.length,
                  ),
                if (app.isLoading) LinearProgressIndicator(color: colors.accent, backgroundColor: Colors.transparent, minHeight: 2),
                Expanded(child: _buildBody(context, app, colors, usuarioAtual)),
              ],
            ),
            if (showHeader)
              Positioned(
                right: 16,
                bottom: 76,
                child: FloatingActionButton(
                  heroTag: 'fab-add-midia',
                  backgroundColor: colors.accent,
                  onPressed: () => _openAddModal(context, colors),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: CineBottomNavigation(
        activeTab: app.activeTab,
        colors: colors,
        onTabChange: (t) => context.read<AppState>().setActiveTab(t),
        atividadesNaoVistas: app.atividadesNaoVistas,
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppState app, AppColors colors, Usuario usuarioAtual) {
    switch (app.activeTab) {
      case ActiveTab.historias:
        return OurStoriesView(
          colors: colors,
          midias: app.midias,
          usuarioAtualId: usuarioAtual.id,
          onSelectMidia: (m) => _openMidiaDetail(context, colors, m),
          onOpenAddMidia: () => _openAddModal(context, colors),
        );
      case ActiveTab.atividades:
        return ActivitiesView(
          colors: colors,
          atividades: app.atividades,
          onSelectMidia: (id) => _openMidiaDetailById(context, colors, id),
        );
      case ActiveTab.perfil:
        return AccountView(
          colors: colors,
          usuarioAtual: usuarioAtual,
          minhaLista: app.minhaLista!,
          onLogout: () => context.read<AppState>().logout(),
          onSelectMidia: (m) => _openMidiaDetail(context, colors, m),
        );
      case ActiveTab.inicio:
        return CatalogView(
          colors: colors,
          filteredMidias: app.filteredMidias,
          statusFilter: app.statusFilter,
          searchQuery: app.searchQuery,
          onSelectMidia: (m) => _openMidiaDetail(context, colors, m),
          onOpenAddModal: () => _openAddModal(context, colors),
        );
    }
  }

  void _openFilterModal(BuildContext context, AppState app, AppColors colors) {
    showFilterModal(
      context: context,
      colors: colors,
      currentSort: app.sortBy,
      onApplySort: (s) => context.read<AppState>().setSortBy(s),
      currentGenres: app.generoFilter,
      onApplyGenres: (g) => context.read<AppState>().setGenreFilter(g),
      currentTipo: app.tipoFilter,
      onApplyTipo: (t) => context.read<AppState>().setTipoFilter(t),
    );
  }

  void _openAddModal(BuildContext context, AppColors colors) {
    final app = context.read<AppState>();
    showAddMidiaModal(
      context: context,
      colors: colors,
      onBuscarExterno: ({required titulo}) => app.buscarExterno(titulo: titulo),
      onAdicionarExterno: ({required origem, required idExterno, required tipo}) =>
          app.adicionarMidiaExterna(origem: origem, idExterno: idExterno, tipo: tipo),
    );
  }

  void _openMidiaDetail(BuildContext context, AppColors colors, Midia midia) =>
      _openMidiaDetailById(context, colors, midia.id);

  void _openMidiaDetailById(BuildContext context, AppColors colors, int midiaId) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => MidiaDetailScreen(colors: colors, midiaId: midiaId)));
  }
}
