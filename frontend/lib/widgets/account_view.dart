import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/lista.dart';
import '../models/usuario.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

const double _avatarSize = 88;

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
    final app = context.watch<AppState>();

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        _buildHeader(context, app),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Column(
            children: [
              _buildEstatisticas(app),
              const SizedBox(height: 16),
              _buildDupla(app),
              const SizedBox(height: 16),
              _card(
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
              _card(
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
              _card(
                padding: const EdgeInsets.all(18),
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
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, AppState app) {
    final capaUrl = app.midiaCapaPerfil?.capaUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: 52),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            // Um pôster em pé (2:3) num banner largo sempre perde altura: mais
            // alto e alinhado ao topo mostra a parte reconhecível do pôster
            // (rosto/título) em vez de só o miolo, que era o que aparecia cortado.
            height: 260,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetworkPoster(url: capaUrl, colors: colors, alignment: Alignment.topCenter),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(0.05), colors.background],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            bottom: -40,
            right: 20,
            child: Row(
              children: [
                _buildAvatar(context),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    usuarioAtual.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.display(color: colors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    return GestureDetector(
      onTap: () => _escolherAvatar(context),
      child: Stack(
        children: [
          Container(
            width: _avatarSize,
            height: _avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.background, width: 4),
            ),
            child: ClipOval(
              child: (usuarioAtual.avatarUrl != null && usuarioAtual.avatarUrl!.isNotEmpty)
                  ? Image.network(
                      usuarioAtual.avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          InitialAvatar(nome: usuarioAtual.nome, colors: colors, size: _avatarSize),
                    )
                  : InitialAvatar(nome: usuarioAtual.nome, colors: colors, size: _avatarSize),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.accent,
                border: Border.all(color: colors.background, width: 2),
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 13),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _escolherAvatar(BuildContext context) async {
    final imagem = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (imagem == null || !context.mounted) return;
    final app = context.read<AppState>();
    final ok = await app.atualizarAvatar(File(imagem.path));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível atualizar a foto.')));
    }
  }

  Widget _buildEstatisticas(AppState app) {
    final minutos = app.minutosAssistidosTotais;
    final horas = minutos ~/ 60;
    final minutosRestantes = minutos % 60;
    final horasLabel = minutosRestantes == 0 ? '${horas}h' : '${horas}h ${minutosRestantes}m';

    return _card(
      child: Row(
        children: [
          Expanded(child: _statTile(horasLabel, 'horas assistidas', Icons.schedule)),
          Container(width: 1, height: 40, color: colors.border),
          Expanded(child: _statTile('${app.totalMidiasAssistidas}', 'mídias assistidas', Icons.local_movies_outlined)),
        ],
      ),
    );
  }

  Widget _statTile(String valor, String rotulo, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.accentSoft, size: 20),
        const SizedBox(height: 8),
        Text(valor, style: AppText.display(color: colors.textPrimary, fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(rotulo,
            textAlign: TextAlign.center,
            style: AppText.body(color: colors.textMuted, fontSize: 11)),
      ],
    );
  }

  Widget _buildDupla(AppState app) {
    final parceiro = app.parceiro;
    return _card(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent.withOpacity(0.18)),
            alignment: Alignment.center,
            child: Icon(Icons.favorite, color: colors.accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SUA DUPLA',
                    style: AppText.body(color: colors.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                const SizedBox(height: 2),
                Text(
                  parceiro?.nome ?? 'Convide alguém pra assistir junto',
                  style: AppText.body(color: colors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsetsGeometry padding = const EdgeInsets.all(20)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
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
