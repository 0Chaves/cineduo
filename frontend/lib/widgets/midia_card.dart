import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

class MidiaCard extends StatelessWidget {
  final Midia midia;
  final AppColors colors;
  final VoidCallback onTap;

  const MidiaCard({
    super.key,
    required this.midia,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surfaceAlt,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetworkPoster(url: midia.capaUrl, colors: colors),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        colors.background.withOpacity(0.9),
                        Colors.transparent,
                        Colors.black.withOpacity(0.35),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
                if (midia.ano != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: _pill(
                      text: '${midia.ano}',
                      background: Colors.black.withOpacity(0.6),
                      textColor: colors.accentSoft,
                    ),
                  ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _statusPill(midia.status),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        midia.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        tipoMidiaLabel(midia.tipo),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(color: colors.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w600),
                      ),
                      if (midia.notas.isNotEmpty) ...[
                        const SizedBox(height: 5),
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

  Widget _statusPill(StatusMidia status) {
    switch (status) {
      case StatusMidia.assistido:
        return _pill(text: 'Assistido', icon: Icons.check, background: colors.accent, textColor: Colors.white);
      case StatusMidia.assistindo:
        return _pill(
          text: 'Assistindo',
          icon: Icons.play_circle_outline,
          background: colors.accentSoft,
          textColor: colors.background,
        );
      case StatusMidia.fila:
        return _pill(
          text: 'Fila',
          icon: Icons.access_time,
          background: Colors.black.withOpacity(0.75),
          textColor: colors.textPrimary,
          iconColor: colors.accentSoft,
        );
      case StatusMidia.desistido:
        return _pill(
          text: 'Desistido',
          icon: Icons.cancel_outlined,
          background: colors.border.withOpacity(0.9),
          textColor: colors.textSecondary,
        );
    }
  }

  Widget _pill({
    required String text,
    required Color background,
    required Color textColor,
    IconData? icon,
    Color? iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: iconColor ?? textColor),
            const SizedBox(width: 3),
          ],
          Text(text, style: AppText.body(color: textColor, fontSize: 9.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
