import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/midia.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'midia_card.dart';

/// Bottom sheet que lista as mídias assistidas de um tipo ainda não
/// favoritadas, pra escolher qual entra no carrossel - aberto pelo card "+"
/// de FavoritosCarousel. Tocar num título já adiciona direto, sem passo de
/// confirmação (mesmo padrão do resultado de busca em AddMidiaModal).
Future<void> showFavoritoPickerModal({
  required BuildContext context,
  required AppColors colors,
  required TipoMidia tipo,
  required String titulo,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _FavoritoPickerModalContent(colors: colors, tipo: tipo, titulo: titulo),
  );
}

class _FavoritoPickerModalContent extends StatefulWidget {
  final AppColors colors;
  final TipoMidia tipo;
  final String titulo;

  const _FavoritoPickerModalContent({required this.colors, required this.tipo, required this.titulo});

  @override
  State<_FavoritoPickerModalContent> createState() => _FavoritoPickerModalContentState();
}

class _FavoritoPickerModalContentState extends State<_FavoritoPickerModalContent> {
  bool _adicionando = false;

  Future<void> _adicionar(Midia midia) async {
    setState(() => _adicionando = true);
    final app = context.read<AppState>();
    final ok = await app.adicionarFavorito(midia.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _adicionando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível adicionar aos favoritos.')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final elegiveis = context.watch<AppState>().midiasElegiveisParaFavoritar(widget.tipo);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: colors.borderStrong, borderRadius: BorderRadius.circular(4)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(widget.titulo,
                            style: AppText.display(color: colors.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: colors.textSecondary),
                        onPressed: _adicionando ? null : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: elegiveis.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              'Você ainda não tem títulos assistidos desse tipo para favoritar.',
                              textAlign: TextAlign.center,
                              style: AppText.body(color: colors.textMuted, fontSize: 13),
                            ),
                          ),
                        )
                      : AbsorbPointer(
                          absorbing: _adicionando,
                          child: GridView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 2 / 3.25,
                            ),
                            itemCount: elegiveis.length,
                            itemBuilder: (context, index) {
                              final midia = elegiveis[index];
                              return MidiaCard(midia: midia, colors: colors, onTap: () => _adicionar(midia));
                            },
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
