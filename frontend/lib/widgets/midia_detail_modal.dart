import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/midia.dart';
import '../models/usuario.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

Future<void> showMidiaDetailModal({
  required BuildContext context,
  required AppColors colors,
  required int midiaId,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _MidiaDetailModalContent(colors: colors, midiaId: midiaId),
  );
}

class _MidiaDetailModalContent extends StatefulWidget {
  final AppColors colors;
  final int midiaId;

  const _MidiaDetailModalContent({required this.colors, required this.midiaId});

  @override
  State<_MidiaDetailModalContent> createState() => _MidiaDetailModalContentState();
}

class _MidiaDetailModalContentState extends State<_MidiaDetailModalContent> {
  List<Comentario>? _comentarios;
  bool _carregandoComentarios = true;
  bool _enviandoComentario = false;
  bool _sinopseExpandida = false;
  final _comentarioController = TextEditingController();
  StreamSubscription<int>? _comentariosAtualizadosSubscription;

  @override
  void initState() {
    super.initState();
    // Adiado pro pós-frame: chamar um método de AppState aqui direto dispara
    // notifyListeners() ainda durante a fase de build deste modal (initState
    // roda no meio do build), o que o Flutter proíbe.
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregarComentarios());

    // Enquanto o modal está aberto, um comentário adicionado/removido pelo
    // outro membro da lista chega aqui em tempo real via SSE - sem isso só
    // apareceria depois de fechar e reabrir o modal.
    _comentariosAtualizadosSubscription = context.read<AppState>().comentariosAtualizados.listen((midiaId) {
      if (midiaId == widget.midiaId) _carregarComentarios();
    });
  }

  @override
  void dispose() {
    _comentariosAtualizadosSubscription?.cancel();
    _comentarioController.dispose();
    super.dispose();
  }

  Future<void> _carregarComentarios() async {
    final lista = await context.read<AppState>().listarComentarios(widget.midiaId);
    if (!mounted) return;
    setState(() {
      _comentarios = lista ?? [];
      _carregandoComentarios = false;
    });
  }

  Future<void> _enviarComentario() async {
    final texto = _comentarioController.text.trim();
    if (texto.isEmpty) return;
    setState(() => _enviandoComentario = true);
    final comentario = await context.read<AppState>().adicionarComentario(widget.midiaId, texto);
    if (!mounted) return;
    setState(() {
      _enviandoComentario = false;
      if (comentario != null) {
        _comentarios = [...?_comentarios, comentario];
        _comentarioController.clear();
      }
    });
  }

  Future<void> _removerComentario(Comentario comentario) async {
    final ok = await context.read<AppState>().removerComentario(widget.midiaId, comentario.id);
    if (!mounted || !ok) return;
    setState(() => _comentarios = _comentarios?.where((c) => c.id != comentario.id).toList());
  }

  void _confirmarRemoverComentario(Comentario comentario) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.colors.surface,
        title: Text('Excluir comentário?', style: AppText.display(color: widget.colors.textPrimary, fontSize: 16)),
        content: Text('Essa ação não pode ser desfeita.',
            style: AppText.body(color: widget.colors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancelar', style: AppText.body(color: widget.colors.textMuted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _removerComentario(comentario);
            },
            child: Text('Excluir',
                style: AppText.body(color: widget.colors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _confirmarRemover(Midia midia) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.colors.surface,
        title: Text('Remover título?', style: AppText.display(color: widget.colors.textPrimary, fontSize: 16)),
        content: Text('Deseja remover "${midia.titulo}" da lista?',
            style: AppText.body(color: widget.colors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancelar', style: AppText.body(color: widget.colors.textMuted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final app = context.read<AppState>();
              final ok = await app.removerMidia(midia.id);
              if (!mounted) return;
              if (ok) {
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível remover.')));
              }
            },
            child: Text('Remover',
                style: AppText.body(color: widget.colors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _marcarComoAssistido(Midia midia) async {
    final dataAtual = midia.dataAssistido != null ? DateTime.tryParse(midia.dataAssistido!) : null;
    final agora = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: dataAtual ?? agora,
      firstDate: DateTime(2000),
      lastDate: agora,
      helpText: 'Quando você assistiu?',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (escolhida == null || !mounted) return;
    await _executarComFeedback(
      () => context.read<AppState>().atualizarStatusMidia(midia.id, StatusMidia.assistido, dataAssistido: escolhida),
    );
  }

  Future<void> _executarComFeedback(Future<bool> Function() acao) async {
    final app = context.read<AppState>();
    final ok = await acao();
    if (!mounted || ok) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível concluir a ação.')));
  }

  Midia? _buscarMidia(AppState app) {
    for (final m in app.midias) {
      if (m.id == widget.midiaId) return m;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final app = context.watch<AppState>();
    final midia = _buscarMidia(app);

    if (midia == null) return const SizedBox.shrink();

    final usuarioAtual = app.usuarioAtual!;
    final minhaNota = midia.notaDe(usuarioAtual.id)?.nota;
    final Usuario? parceiro = app.minhaLista?.membros.where((u) => u.id != usuarioAtual.id).firstOrNull;
    final notaParceiro = parceiro != null ? midia.notaDe(parceiro.id)?.nota : null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: colors.borderStrong, borderRadius: BorderRadius.circular(4)),
                ),
                _buildHeaderBar(colors, midia),
                _buildStatusRow(colors, midia),
                _buildRatingRow(colors, minhaNota, parceiro, notaParceiro),
                const Divider(height: 24),
                Expanded(
                  child: _carregandoComentarios
                      ? Center(child: CircularProgressIndicator(color: colors.accent))
                      : _buildComentarios(colors, usuarioAtual, scrollController),
                ),
                _buildComposer(colors),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderBar(AppColors colors, Midia midia) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (midia.capaUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(width: 56, height: 80, child: NetworkPoster(url: midia.capaUrl, colors: colors)),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(midia.titulo,
                    style: AppText.display(color: colors.textPrimary, fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  [
                    tipoMidiaLabel(midia.tipo),
                    if (midia.ano != null) '${midia.ano}',
                  ].join(' • '),
                  style: AppText.body(color: colors.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                if (midia.status == StatusMidia.assistido && midia.dataAssistido != null) ...[
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => _marcarComoAssistido(midia),
                    child: Row(
                      children: [
                        Icon(Icons.event_available, size: 12, color: colors.accent),
                        const SizedBox(width: 4),
                        Text('Assistido em ${_formatarData(midia.dataAssistido!)}',
                            style: AppText.body(color: colors.accent, fontSize: 11, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 5),
                        Icon(Icons.edit, size: 11, color: colors.textMuted),
                      ],
                    ),
                  ),
                ],
                if (midia.sinopse != null && midia.sinopse!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _buildSinopse(colors, midia.sinopse!),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: colors.accent),
            onPressed: () => _confirmarRemover(midia),
          ),
          IconButton(
            icon: Icon(Icons.close, color: colors.textSecondary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildSinopse(AppColors colors, String sinopse) {
    final style = AppText.body(color: colors.textMuted, fontSize: 11.5, height: 1.3);
    return LayoutBuilder(
      builder: (context, constraints) {
        final tp = TextPainter(
          text: TextSpan(text: sinopse, style: style),
          maxLines: 3,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: constraints.maxWidth);
        final estoura = tp.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sinopse,
                maxLines: _sinopseExpandida ? null : 3,
                overflow: _sinopseExpandida ? TextOverflow.visible : TextOverflow.ellipsis,
                style: style),
            if (estoura)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: GestureDetector(
                  onTap: () => setState(() => _sinopseExpandida = !_sinopseExpandida),
                  child: Text(_sinopseExpandida ? 'Ver menos' : 'Ver mais',
                      style: AppText.body(color: colors.accent, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStatusRow(AppColors colors, Midia midia) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: StatusMidia.values.map((status) {
          final isSelected = midia.status == status;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InkWell(
                // Tocar no status que já está ativo não refaz a chamada - só
                // gastaria requisição. "Assistido" é exceção porque é por ele
                // que se reedita a data assistida.
                onTap: isSelected && status != StatusMidia.assistido
                    ? null
                    : () => status == StatusMidia.assistido
                        ? _marcarComoAssistido(midia)
                        : _executarComFeedback(() => context.read<AppState>().atualizarStatusMidia(midia.id, status)),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? colors.accent : colors.background,
                    border: Border.all(color: isSelected ? colors.accent : colors.borderStrong),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(statusMidiaLabel(status),
                      textAlign: TextAlign.center,
                      style: AppText.body(
                          color: isSelected ? Colors.white : colors.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRatingRow(AppColors colors, int? minhaNota, Usuario? parceiro, int? notaParceiro) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sua nota', style: AppText.body(color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SeletorNota(
            notaAtual: minhaNota,
            colors: colors,
            onSelecionar: (nota) => _executarComFeedback(() => context.read<AppState>().avaliarMidia(widget.midiaId, nota)),
          ),
          if (parceiro != null) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: minhaNota != null
                      ? NotaCompleta(nome: '', nota: minhaNota, colors: colors, rotulo: 'Minha nota')
                      : Text('Você ainda não avaliou',
                          style: AppText.body(color: colors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  child: notaParceiro != null
                      ? NotaCompleta(nome: parceiro.nome, nota: notaParceiro, colors: colors, rotulo: 'Nota de ${parceiro.nome}')
                      : Text('${parceiro.nome} ainda não avaliou',
                          style: AppText.body(color: colors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComentarios(AppColors colors, Usuario usuarioAtual, ScrollController scrollController) {
    final comentarios = _comentarios ?? [];
    if (comentarios.isEmpty) {
      return Center(
        child: Text('Nenhum comentário ainda. Seja o primeiro!',
            style: AppText.body(color: colors.textMuted, fontSize: 12.5)),
      );
    }
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      itemCount: comentarios.length,
      itemBuilder: (context, index) {
        final comentario = comentarios[index];
        final isMeu = comentario.usuario.id == usuarioAtual.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: isMeu ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Container(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isMeu ? colors.accent : colors.surfaceAlt,
                    border: isMeu ? null : Border.all(color: colors.border),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(comentario.usuario.nome,
                          style: AppText.body(
                              color: isMeu ? Colors.white70 : colors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(comentario.texto,
                          style: AppText.body(color: isMeu ? Colors.white : colors.textPrimary, fontSize: 13, height: 1.35)),
                    ],
                  ),
                ),
              ),
              if (isMeu)
                IconButton(
                  icon: Icon(Icons.close, size: 14, color: colors.textMuted),
                  onPressed: () => _confirmarRemoverComentario(comentario),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildComposer(AppColors colors) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: colors.borderStrong),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _comentarioController,
                onSubmitted: (_) => _enviarComentario(),
                style: AppText.body(color: colors.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Escrever um comentário...',
                  hintStyle: AppText.body(color: colors.textMuted, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _enviandoComentario ? null : _enviarComentario,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
              child: _enviandoComentario
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send, color: Colors.white, size: 17),
            ),
          ),
        ],
      ),
    );
  }

  String _formatarData(String isoDate) {
    final data = DateTime.tryParse(isoDate);
    if (data == null) return isoDate;
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
