import 'package:flutter/material.dart';

import '../models/temporada.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

/// Lista de temporadas expansíveis com seus episódios, cada um marcável
/// individualmente. Primeiro widget de acordeão do projeto - segue o estilo
/// visual já estabelecido (Container+InkWell+AppColors/AppText) em vez do
/// ExpansionTile padrão do Material, que destoaria do resto do app.
class TemporadasSection extends StatefulWidget {
  final AppColors colors;
  final bool carregando;
  final bool erro;
  final List<Temporada> temporadas;
  final ValueChanged<Episodio> onToggleEpisodio;
  final void Function(Temporada temporada, bool novoAssistido) onToggleTemporada;
  final VoidCallback onTentarNovamente;

  const TemporadasSection({
    super.key,
    required this.colors,
    required this.carregando,
    required this.erro,
    required this.temporadas,
    required this.onToggleEpisodio,
    required this.onToggleTemporada,
    required this.onTentarNovamente,
  });

  @override
  State<TemporadasSection> createState() => _TemporadasSectionState();
}

class _TemporadasSectionState extends State<TemporadasSection> {
  final Set<int> _expandidas = {};

  @override
  Widget build(BuildContext context) {
    if (widget.carregando) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: widget.colors.accent)),
      );
    }
    if (widget.erro && widget.temporadas.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: InkWell(
          onTap: widget.onTentarNovamente,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.colors.surfaceAlt,
              border: Border.all(color: widget.colors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.refresh, size: 18, color: widget.colors.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Não foi possível carregar os episódios. Toque para tentar de novo.',
                      style: AppText.body(color: widget.colors.textSecondary, fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (widget.temporadas.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: widget.temporadas.map(_buildTemporada).toList()),
    );
  }

  Widget _buildTemporada(Temporada temporada) {
    final colors = widget.colors;
    final expandida = _expandidas.contains(temporada.numero);
    final completa = temporada.episodios.isNotEmpty && temporada.totalAssistidos == temporada.episodios.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: colors.surfaceAlt, border: Border.all(color: colors.border), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => expandida ? _expandidas.remove(temporada.numero) : _expandidas.add(temporada.numero)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(temporada.rotulo,
                        style: AppText.display(color: colors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  Text('${temporada.totalAssistidos}/${temporada.episodios.length}',
                      style: AppText.body(color: colors.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 4),
                  // InkWell próprio, aninhado no InkWell do card: toque aqui
                  // marca/desmarca a temporada inteira, sem disparar também
                  // o expandir/recolher do card por baixo (o Flutter resolve
                  // qual InkWell "ganha" o toque, não propaga os dois).
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: temporada.episodios.isEmpty ? null : () => widget.onToggleTemporada(temporada, !completa),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(completa ? Icons.check_circle : Icons.check_circle_outline,
                          size: 18, color: completa ? colors.accent : colors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(expandida ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: colors.textSecondary),
                ],
              ),
            ),
          ),
          if (expandida) ...temporada.episodios.map(_buildEpisodio),
        ],
      ),
    );
  }

  Widget _buildEpisodio(Episodio episodio) {
    final colors = widget.colors;
    return InkWell(
      onTap: () => widget.onToggleEpisodio(episodio),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(width: 64, height: 36, child: NetworkPoster(url: episodio.capaUrl, colors: colors)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${episodio.numero}. ${episodio.titulo ?? "Episódio ${episodio.numero}"}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(color: colors.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  if (episodio.dataExibicao != null)
                    Text(_formatarData(episodio.dataExibicao!), style: AppText.body(color: colors.textMuted, fontSize: 10.5)),
                ],
              ),
            ),
            Icon(
              episodio.assistido ? Icons.check_circle : Icons.radio_button_unchecked,
              color: episodio.assistido ? colors.accent : colors.textMuted,
              size: 22,
            ),
          ],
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
