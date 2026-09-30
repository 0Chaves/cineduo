import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class CineBottomNavigation extends StatelessWidget {
  final ActiveTab activeTab;
  final AppColors colors;
  final ValueChanged<ActiveTab> onTabChange;
  final int atividadesNaoVistas;

  const CineBottomNavigation({
    super.key,
    required this.activeTab,
    required this.colors,
    required this.onTabChange,
    required this.atividadesNaoVistas,
  });

  static const _tabs = [
    (tab: ActiveTab.inicio, label: 'Início', icon: Icons.home_rounded),
    (tab: ActiveTab.historias, label: 'Histórico', icon: Icons.menu_book_rounded),
    (tab: ActiveTab.atividades, label: 'Atividades', icon: Icons.notifications_rounded),
    (tab: ActiveTab.perfil, label: 'Perfil', icon: Icons.person_rounded),
  ];

  /// Contador de atividades novas sobre o sino. A borda na cor do fundo
  /// destaca o círculo do ícone que fica atrás dele.
  Widget _badgeNaoVistas() {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.accent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.background, width: 1.5),
      ),
      child: Text(
        atividadesNaoVistas > 99 ? '99+' : '$atividadesNaoVistas',
        style: AppText.body(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, height: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background.withOpacity(0.97),
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _tabs.map((t) {
              final isActive = activeTab == t.tab;
              return InkWell(
                onTap: () => onTabChange(t.tab),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 48,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isActive ? colors.accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(
                              t.icon,
                              size: 18,
                              color: isActive ? Colors.white : colors.textMuted,
                            ),
                          ),
                          if (t.tab == ActiveTab.atividades && atividadesNaoVistas > 0)
                            Positioned(right: 7, top: -4, child: _badgeNaoVistas()),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        t.label,
                        style: AppText.body(
                          color: isActive ? colors.accent : colors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
