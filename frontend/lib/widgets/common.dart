import 'package:flutter/material.dart';
import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Usado quando a mídia não tem capa (ou a URL cadastrada não carrega).
const String _fallbackPosterUrl =
    'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=600&auto=format&fit=crop&q=80';

/// Imagem de rede com estado de erro e placeholder, equivalente ao
/// comportamento de `onError` usado nos componentes React originais.
class NetworkPoster extends StatefulWidget {
  final String? url;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final AppColors colors;

  /// Qual parte da imagem fica visível quando `fit` recorta (ex: pôster em
  /// pé num espaço largo) - o padrão, centro, costuma mostrar só o miolo.
  final Alignment alignment;

  const NetworkPoster({
    super.key,
    required this.url,
    required this.colors,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.alignment = Alignment.center,
  });

  @override
  State<NetworkPoster> createState() => _NetworkPosterState();
}

class _NetworkPosterState extends State<NetworkPoster> {
  bool _hasError = false;

  @override
  void didUpdateWidget(covariant NetworkPoster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _hasError = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final src = (_hasError || widget.url == null || widget.url!.isEmpty)
        ? _fallbackPosterUrl
        : widget.url!;

    final image = Image.network(
      src,
      fit: widget.fit,
      alignment: widget.alignment,
      errorBuilder: (context, error, stackTrace) {
        if (!_hasError) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _hasError = true);
          });
        }
        return Container(
          color: colors.surfaceAlt,
          alignment: Alignment.center,
          child: Icon(Icons.movie_creation_outlined, color: colors.textMuted, size: 28),
        );
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(color: colors.surfaceAlt);
      },
    );

    if (widget.borderRadius != null) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: image);
    }
    return image;
  }
}

/// Avatar de um usuário: mostra a foto de perfil quando existe (`avatarUrl`),
/// ou um círculo com a inicial do nome quando não há foto ou a URL falha ao
/// carregar - usado em todo lugar que precisa representar uma pessoa (feed de
/// atividades, membros da lista, comentários, etc).
class UserAvatar extends StatelessWidget {
  final String nome;
  final String? avatarUrl;
  final AppColors colors;
  final double size;

  /// Substitui a inicial como fallback quando não há foto (ex: o coração de
  /// "Sua Dupla" antes de haver parceiro). Continua do tamanho de `size`.
  final Widget? fallback;

  const UserAvatar({super.key, required this.nome, this.avatarUrl, required this.colors, this.size = 40, this.fallback});

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl;
    if (url == null || url.isEmpty) return _fallback();
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      ),
    );
  }

  Widget _fallback() {
    if (fallback == null) return _inicial();
    return SizedBox(width: size, height: size, child: fallback);
  }

  Widget _inicial() {
    final inicial = nome.trim().isNotEmpty ? nome.trim()[0].toUpperCase() : '?';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
      child: Text(
        inicial,
        style: AppText.display(color: Colors.white, fontSize: size * 0.42, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Badge compacto (emoji + nome de quem avaliou) - usado em espaços pequenos
/// como o card do catálogo e a linha do tempo, onde não cabe a palavra por
/// extenso.
class NotaBadge extends StatelessWidget {
  final String nome;
  final int nota;
  final AppColors colors;

  const NotaBadge({super.key, required this.nome, required this.nota, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: colors.surfaceAlt, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(notaEmoji(nota), style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            nome,
            style: AppText.body(color: colors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Exibição completa (emoji grande + palavra + "nota de {nome}") - usada no
/// modal de detalhe, onde há espaço de sobra.
class NotaCompleta extends StatelessWidget {
  final String nome;
  final int nota;
  final AppColors colors;
  final String? rotulo;

  const NotaCompleta({super.key, required this.nome, required this.nota, required this.colors, this.rotulo});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(notaEmoji(nota), style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(notaRotulo(nota),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(color: colors.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w700)),
              Text(rotulo ?? 'nota de $nome',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(color: colors.textMuted, fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Seletor de nota (1 a 5), cada opção com seu emoji + palavra. Substitui os
/// corações antigos como controle interativo de "minha nota".
class SeletorNota extends StatelessWidget {
  final int? notaAtual;
  final ValueChanged<int> onSelecionar;
  final AppColors colors;

  const SeletorNota({super.key, required this.notaAtual, required this.onSelecionar, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(5, (i) {
        final nota = i + 1;
        final isSelected = notaAtual == nota;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: nota < 5 ? 6 : 0),
            child: InkWell(
              onTap: () => onSelecionar(nota),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                decoration: BoxDecoration(
                  color: isSelected ? colors.accent.withOpacity(0.18) : colors.background,
                  border: Border.all(color: isSelected ? colors.accent : colors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(notaEmoji(nota), style: const TextStyle(fontSize: 20)),
                    const SizedBox(height: 2),
                    Text(
                      notaRotulo(nota),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: AppText.body(
                        color: isSelected ? colors.accent : colors.textMuted,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
