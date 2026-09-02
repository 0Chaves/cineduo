import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

class OurStoriesView extends StatelessWidget {
  final AppColors colors;
  final List<Midia> midias;
  final int usuarioAtualId;
  final ValueChanged<Midia> onSelectMidia;
  final VoidCallback onOpenAddMidia;

  const OurStoriesView({
    super.key,
    required this.colors,
    required this.midias,
    required this.usuarioAtualId,
    required this.onSelectMidia,
    required this.onOpenAddMidia,
  });

  @override
  Widget build(BuildContext context) {
    final assistidos = midias.where((m) => m.status == StatusMidia.assistido).toList();
    final avaliadosPorMim = midias.where((m) => m.notaDe(usuarioAtualId) != null).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [colors.accent.withOpacity(0.2), colors.surface, colors.background],
            ),
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.favorite, size: 16, color: colors.accent),
                  const SizedBox(width: 6),
                  Text('DIÁRIO DA DUPLA',
                      style: AppText.body(color: colors.accent, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ],
              ),
              const SizedBox(height: 6),
              Text('Nossas Histórias',
                  style: AppText.display(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Cada sessão a dois deixa uma marca, um abraço e uma lembrança única.',
                  style: AppText.body(color: colors.textSecondary, fontSize: 12.5)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _statBox('${assistidos.length}', 'Assistidos', colors.accent)),
                  const SizedBox(width: 10),
                  Expanded(child: _statBox('$avaliadosPorMim', 'Avaliados por Mim', colors.accentSoft)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Icon(Icons.calendar_today, size: 14, color: colors.accent),
            const SizedBox(width: 8),
            Text('LINHA DO TEMPO',
                style: AppText.body(color: colors.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          ],
        ),
        const SizedBox(height: 14),
        if (assistidos.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Icon(Icons.movie_outlined, size: 44, color: colors.textMuted),
                const SizedBox(height: 10),
                Text('Nenhum título assistido ainda',
                    style: AppText.display(color: colors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'Marque um título como assistido para começar a registrar as opiniões e memórias de vocês!',
                  textAlign: TextAlign.center,
                  style: AppText.body(color: colors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: onOpenAddMidia,
                  style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0),
                  child: Text('Adicionar Primeiro Título',
                      style: AppText.body(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          )
        else
          ...assistidos.map((midia) => _buildTimelineCard(context, midia)),
      ],
    );
  }

  Widget _statBox(String value, String label, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: colors.background.withOpacity(0.7),
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(value, style: AppText.display(color: valueColor, fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: AppText.body(color: colors.textMuted, fontSize: 9, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(BuildContext context, Midia midia) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onSelectMidia(midia),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 76, height: 108, child: NetworkPoster(url: midia.capaUrl, colors: colors)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(midia.titulo,
                          style: AppText.display(color: colors.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        [
                          tipoMidiaLabel(midia.tipo),
                          if (midia.ano != null) '${midia.ano}',
                          if (midia.dataAssistido != null) 'Assistido em ${_formatarData(midia.dataAssistido!)}',
                        ].join(' • '),
                        style: AppText.body(color: colors.textMuted, fontSize: 10.5),
                      ),
                      if (midia.notas.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: midia.notas
                              .map((n) => NotaBadge(nome: n.usuario.nome, nota: n.nota, colors: colors))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatarData(String isoDate) {
    final data = DateTime.tryParse(isoDate);
    if (data == null) return isoDate;
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }
}
