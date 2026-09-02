import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lista.dart';
import '../models/usuario.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class AccountView extends StatelessWidget {
  final AppColors colors;
  final Usuario usuarioAtual;
  final Lista minhaLista;
  final VoidCallback onLogout;

  const AccountView({
    super.key,
    required this.colors,
    required this.usuarioAtual,
    required this.minhaLista,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Text('MEMBROS DA LISTA',
                  style: AppText.body(color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              const SizedBox(height: 14),
              ...minhaLista.membros.map((membro) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _membroTile(membro, membro.id == usuarioAtual.id),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SUA LISTA',
                  style: AppText.body(color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
              const SizedBox(height: 10),
              Text(minhaLista.nome,
                  style: AppText.display(color: colors.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.background,
                  border: Border.all(color: colors.borderStrong),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        minhaLista.codigoConvite,
                        style: AppText.display(color: colors.accent, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 3),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy_rounded, size: 18, color: colors.accentSoft),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: minhaLista.codigoConvite));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código copiado!')));
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onLogout,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colors.accent.withOpacity(0.4)),
                backgroundColor: colors.accent.withOpacity(0.12),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: Icon(Icons.logout, size: 16, color: colors.accentSoft),
              label: Text('Sair da Sessão',
                  style: AppText.body(color: colors.accentSoft, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _membroTile(Usuario membro, bool souEu) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent.withOpacity(0.18)),
          alignment: Alignment.center,
          child: Text(
            membro.nome.isNotEmpty ? membro.nome[0].toUpperCase() : '?',
            style: AppText.display(color: colors.accent, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${membro.nome}${souEu ? ' (você)' : ''}',
                  style: AppText.body(color: colors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
              Text(membro.email, style: AppText.body(color: colors.textMuted, fontSize: 11.5)),
            ],
          ),
        ),
      ],
    );
  }
}
