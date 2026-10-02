import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

const double _cardWidth = 104;

/// Carrossel horizontal de favoritos de um tipo (filme/série/anime) na tela
/// de perfil. Primeiro item é sempre um card vazio com "+" para adicionar a
/// partir do catálogo de assistidos; os demais mostram só o banner, o nome
/// abaixo e o ano em uma tag sobre o pôster - sem status, nota ou qualquer
/// outra informação (diferente do MidiaCard do catálogo).
class FavoritosCarousel extends StatelessWidget {
  final AppColors colors;
  final String titulo;
  final List<Midia> midias;
  final VoidCallback onAdicionar;
  final ValueChanged<Midia> onSelecionar;
  final ValueChanged<Midia> onRemover;

  const FavoritosCarousel({
    super.key,
    required this.colors,
    required this.titulo,
    required this.midias,
    required this.onAdicionar,
    required this.onSelecionar,
    required this.onRemover,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 0, 20),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Text(titulo,
                style: AppText.body(color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 190,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 20),
              children: [
                ...midias.map(_buildFavoritoCard),
                _buildAdicionarCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdicionarCard() {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: onAdicionar,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: _cardWidth,
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: Container(
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.1),
                border: Border.all(color: colors.accent.withOpacity(0.5)),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.add_rounded, color: colors.accent, size: 30),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFavoritoCard(Midia midia) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: SizedBox(
        width: _cardWidth,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onSelecionar(midia),
            onLongPress: () => onRemover(midia),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 2 / 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: NetworkPoster(url: midia.capaUrl, colors: colors),
                      ),
                      if (midia.ano != null)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration:
                                BoxDecoration(color: Colors.black.withOpacity(0.65), borderRadius: BorderRadius.circular(20)),
                            child: Text('${midia.ano}',
                                style: AppText.body(color: colors.accentSoft, fontSize: 9.5, fontWeight: FontWeight.w800)),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  midia.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(color: colors.textPrimary, fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
