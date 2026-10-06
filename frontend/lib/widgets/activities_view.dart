import 'package:flutter/material.dart';

import '../models/atividade.dart';
import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

/// Feed de notificações da lista, estilo Instagram: mais recente primeiro,
/// avatar com a inicial de quem fez a ação e o tempo relativo desde então.
class ActivitiesView extends StatelessWidget {
  final AppColors colors;
  final List<Atividade> atividades;
  final ValueChanged<int> onSelectMidia;

  const ActivitiesView({super.key, required this.colors, required this.atividades, required this.onSelectMidia});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(colors),
        Expanded(
          child: atividades.isEmpty
              ? _buildEmptyState(colors)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: atividades.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: colors.border),
                  itemBuilder: (context, index) => _buildItem(colors, atividades[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildHeader(AppColors colors) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        child: Row(
          children: [
            Icon(Icons.notifications_rounded, size: 20, color: colors.accent),
            const SizedBox(width: 8),
            Text('Atividades', style: AppText.display(color: colors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none_rounded, size: 44, color: colors.textMuted),
            const SizedBox(height: 10),
            Text('Nenhuma atividade ainda',
                style: AppText.display(color: colors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'Assim que alguém mexer na lista, as novidades aparecem aqui.',
              textAlign: TextAlign.center,
              style: AppText.body(color: colors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(AppColors colors, Atividade atividade) {
    final midiaId = atividade.midiaId;
    return InkWell(
      // null desativa o toque (sem ripple) - caso de MIDIA_REMOVIDA e de
      // atividades antigas, de antes dessa coluna existir no backend.
      onTap: midiaId == null ? null : () => onSelectMidia(midiaId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserAvatar(nome: atividade.usuario.nome, avatarUrl: atividade.usuario.avatarUrl, colors: colors, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDescricao(colors, atividade),
                  const SizedBox(height: 4),
                  Text(formatarTempoRelativo(atividade.criadoEm),
                      style: AppText.body(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescricao(AppColors colors, Atividade atividade) {
    final nomeStyle = AppText.body(color: colors.textPrimary, fontSize: 13, fontWeight: FontWeight.w800);
    final textoStyle = AppText.body(color: colors.textPrimary, fontSize: 13, height: 1.35);
    final tituloStyle = AppText.body(color: colors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700);

    switch (atividade.tipo) {
      case TipoAtividade.comentarioAdicionado:
        return RichText(
          text: TextSpan(children: [
            TextSpan(text: atividade.usuario.nome, style: nomeStyle),
            TextSpan(text: ' adicionou um novo comentário em ', style: textoStyle),
            TextSpan(text: '"${atividade.midiaTitulo}"', style: tituloStyle),
          ]),
        );
      case TipoAtividade.midiaAdicionada:
        return RichText(
          text: TextSpan(children: [
            TextSpan(text: atividade.usuario.nome, style: nomeStyle),
            TextSpan(text: ' adicionou ', style: textoStyle),
            TextSpan(text: '"${atividade.midiaTitulo}"', style: tituloStyle),
            TextSpan(text: ' à lista', style: textoStyle),
          ]),
        );
      case TipoAtividade.midiaStatusAlterada:
        return RichText(
          text: TextSpan(children: [
            TextSpan(text: atividade.usuario.nome, style: nomeStyle),
            TextSpan(text: ' moveu ', style: textoStyle),
            TextSpan(text: '"${atividade.midiaTitulo}"', style: tituloStyle),
            TextSpan(text: ' para ', style: textoStyle),
            TextSpan(
                text: atividade.statusNovo != null ? statusMidiaLabel(atividade.statusNovo!) : '',
                style: tituloStyle.copyWith(color: colors.accent)),
          ]),
        );
      case TipoAtividade.midiaRemovida:
        return RichText(
          text: TextSpan(children: [
            TextSpan(text: atividade.usuario.nome, style: nomeStyle),
            TextSpan(text: ' removeu ', style: textoStyle),
            TextSpan(text: '"${atividade.midiaTitulo}"', style: tituloStyle),
            TextSpan(text: ' da lista', style: textoStyle),
          ]),
        );
    }
  }
}
