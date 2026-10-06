import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/midia.dart';
import '../models/temporada.dart';
import '../models/usuario.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/common.dart';
import '../widgets/temporadas_section.dart';

class MidiaDetailScreen extends StatefulWidget {
  final AppColors colors;
  final int midiaId;

  const MidiaDetailScreen({super.key, required this.colors, required this.midiaId});

  @override
  State<MidiaDetailScreen> createState() => _MidiaDetailScreenState();
}

class _MidiaDetailScreenState extends State<MidiaDetailScreen> {
  List<Comentario>? _comentarios;
  bool _carregandoComentarios = true;
  bool _enviandoComentario = false;
  bool _sinopseExpandida = false;
  final _comentarioController = TextEditingController();
  final _scrollController = ScrollController();
  StreamSubscription<int>? _comentariosAtualizadosSubscription;

  List<Temporada>? _temporadas;
  bool _carregandoTemporadas = true;
  bool _erroTemporadas = false;
  StreamSubscription<int>? _episodiosAtualizadosSubscription;

  @override
  void initState() {
    super.initState();
    // Adiado pro pós-frame: chamar um método de AppState aqui direto dispara
    // notifyListeners() ainda durante a fase de build desta tela (initState
    // roda no meio do build), o que o Flutter proíbe.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarComentarios();
      _carregarTemporadas();
    });

    // Enquanto a tela está aberta, um comentário adicionado/removido pelo
    // outro membro da lista chega aqui em tempo real via SSE - sem isso só
    // apareceria depois de fechar e reabrir a tela.
    _comentariosAtualizadosSubscription = context.read<AppState>().comentariosAtualizados.listen((midiaId) {
      if (midiaId == widget.midiaId) _carregarComentarios();
    });
    _episodiosAtualizadosSubscription = context.read<AppState>().episodiosAtualizados.listen((midiaId) {
      if (midiaId == widget.midiaId) _carregarTemporadas();
    });
  }

  @override
  void dispose() {
    _comentariosAtualizadosSubscription?.cancel();
    _episodiosAtualizadosSubscription?.cancel();
    _comentarioController.dispose();
    _scrollController.dispose();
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

  Future<void> _carregarTemporadas() async {
    final midia = _buscarMidia(context.read<AppState>());
    if (midia == null || !midia.suportaEpisodios) {
      if (mounted) setState(() => _carregandoTemporadas = false);
      return;
    }
    if (mounted && _erroTemporadas) setState(() => _carregandoTemporadas = true);
    final lista = await context.read<AppState>().listarTemporadas(widget.midiaId);
    if (!mounted) return;
    setState(() {
      // Falha (null) não pode virar "sem temporadas": foi assim que um erro
      // do servidor ficou invisível, com a seção simplesmente sumindo.
      _temporadas = lista ?? _temporadas ?? [];
      _erroTemporadas = lista == null;
      _carregandoTemporadas = false;
    });
  }

  Future<void> _alternarEpisodio(Episodio episodio) async {
    final app = context.read<AppState>();
    final atualizado = await app.marcarEpisodio(widget.midiaId, episodio.id, !episodio.assistido);
    if (!mounted) return;
    if (atualizado == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível concluir a ação.')));
      return;
    }
    setState(() {
      _temporadas = _temporadas?.map((t) {
        if (!t.episodios.any((e) => e.id == atualizado.id)) return t;
        return Temporada(
          id: t.id,
          numero: t.numero,
          nome: t.nome,
          episodios: t.episodios.map((e) => e.id == atualizado.id ? atualizado : e).toList(),
        );
      }).toList();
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

  /// Série/anime com tracking de episódio: marcar "Assistido" pergunta se os
  /// especiais contam antes de marcar tudo (ver _abrirMarcarTodos) - mesmo
  /// fluxo do botão "Marcar como assistido" abaixo das temporadas. Filme,
  /// mídia manual, ou série já assistida (reeditar a data) seguem o fluxo antigo.
  Future<void> _clicarAssistido(Midia midia) async {
    if (midia.suportaEpisodios && midia.status != StatusMidia.assistido) {
      await _abrirMarcarTodos(midia);
      return;
    }
    await _marcarComoAssistido(midia);
  }

  /// Pergunta se os episódios especiais contam e marca os episódios
  /// correspondentes como assistidos - compartilhado pelo toque na tag
  /// "Assistido" e pelo botão "Marcar como assistido" abaixo das temporadas.
  Future<void> _abrirMarcarTodos(Midia midia) async {
    final temporadas = _temporadas ?? await context.read<AppState>().listarTemporadas(widget.midiaId) ?? [];
    final total = temporadas.fold<int>(0, (soma, t) => soma + t.episodios.length);
    if (total == 0) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Esta mídia não tem episódios para marcar.')));
      }
      return;
    }
    if (!mounted) return;
    final incluirEspeciais = await _escolherEscopoMarcarTodos();
    if (incluirEspeciais == null || !mounted) return;

    final app = context.read<AppState>();
    final atualizadas = await app.marcarTodosEpisodios(midia.id, incluirEspeciais: incluirEspeciais);
    if (!mounted) return;
    if (atualizadas == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível concluir a ação.')));
      return;
    }
    setState(() => _temporadas = atualizadas);
  }

  /// null = cancelado, false = só temporadas regulares, true = inclui especiais.
  Future<bool?> _escolherEscopoMarcarTodos() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.colors.surface,
        title: Text('Marcar como assistido', style: AppText.display(color: widget.colors.textPrimary, fontSize: 16)),
        content: Text('Os episódios especiais também entram?',
            style: AppText.body(color: widget.colors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancelar', style: AppText.body(color: widget.colors.textMuted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Apenas temporadas principais',
                style: AppText.body(color: widget.colors.textSecondary, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Tudo (incluindo especiais)',
                style: AppText.body(color: widget.colors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// Toque no botão de "temporada completa" dentro do card (não no card como
  /// um todo, que só expande/recolhe) - marca ou desmarca de uma vez todos
  /// os episódios daquela temporada, sempre com confirmação antes.
  Future<void> _alternarTemporada(Temporada temporada, bool novoAssistido) async {
    final confirmar = await _confirmarAlternarTemporada(temporada, novoAssistido);
    if (confirmar != true || !mounted) return;
    final app = context.read<AppState>();
    final atualizadas = await app.marcarTemporada(widget.midiaId, temporada.id, novoAssistido);
    if (!mounted) return;
    if (atualizadas == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.erro ?? 'Não foi possível concluir a ação.')));
      return;
    }
    setState(() => _temporadas = atualizadas);
  }

  Future<bool?> _confirmarAlternarTemporada(Temporada temporada, bool novoAssistido) {
    final total = temporada.episodios.length;
    final plural = total == 1 ? '' : 's';
    final titulo = novoAssistido ? 'Marcar temporada como assistida?' : 'Desmarcar temporada?';
    final mensagem = novoAssistido
        ? 'Isso vai marcar os $total episódio$plural de "${temporada.rotulo}" como assistidos.'
        : 'Isso vai desmarcar os $total episódio$plural de "${temporada.rotulo}".';
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.colors.surface,
        title: Text(titulo, style: AppText.display(color: widget.colors.textPrimary, fontSize: 16)),
        content: Text(mensagem, style: AppText.body(color: widget.colors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancelar', style: AppText.body(color: widget.colors.textMuted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(novoAssistido ? 'Marcar' : 'Desmarcar',
                style: AppText.body(color: widget.colors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// Série/anime com progresso de episódio: voltar pra Fila reseta esse
  /// progresso no servidor (ver MidiaService.atualizarStatus) - confirma
  /// antes, já que apaga o que já tinha sido marcado.
  Future<void> _clicarFila(Midia midia) async {
    if (midia.suportaEpisodios) {
      final temporadas = _temporadas ?? await context.read<AppState>().listarTemporadas(widget.midiaId) ?? [];
      final assistidos = temporadas.fold<int>(0, (soma, t) => soma + t.totalAssistidos);
      if (assistidos > 0) {
        if (!mounted) return;
        final confirmar = await _confirmarMoverParaFila(assistidos);
        if (confirmar != true || !mounted) return;
      }
    }
    await _executarComFeedback(() => context.read<AppState>().atualizarStatusMidia(midia.id, StatusMidia.fila));
  }

  Future<bool?> _confirmarMoverParaFila(int assistidos) {
    final plural = assistidos == 1 ? '' : 's';
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.colors.surface,
        title: Text('Mover para Fila?', style: AppText.display(color: widget.colors.textPrimary, fontSize: 16)),
        content: Text('Deseja mover para Fila e remover $assistidos episódio$plural visto$plural?',
            style: AppText.body(color: widget.colors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancelar', style: AppText.body(color: widget.colors.textMuted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Mover para Fila',
                style: AppText.body(color: widget.colors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _aoTocarStatus(Midia midia, StatusMidia status) {
    switch (status) {
      case StatusMidia.assistido:
        _clicarAssistido(midia);
      case StatusMidia.fila:
        _clicarFila(midia);
      default:
        _executarComFeedback(() => context.read<AppState>().atualizarStatusMidia(midia.id, status));
    }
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

    return Scaffold(
      backgroundColor: colors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(18),
            child: _iconeCircularAppBar(Icons.arrow_back),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: PopupMenuButton<String>(
              color: colors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              onSelected: (valor) {
                if (valor == 'remover') _confirmarRemover(midia);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'remover',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: colors.accent, size: 18),
                      const SizedBox(width: 10),
                      Text('Remover da lista',
                          style: AppText.body(color: colors.accent, fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
              child: _iconeCircularAppBar(Icons.more_vert),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                _buildBanner(colors, midia),
                SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: _alturaBanner(context)),
                      // Fundo opaco: é o que faz este bloco cobrir o banner
                      // de verdade conforme sobe, em vez de deixá-lo
                      // transparecer por baixo durante a rolagem.
                      Container(
                        color: colors.background,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfo(colors, midia),
                            _buildStatusRow(colors, midia),
                            _buildRatingRow(colors, minhaNota, parceiro, notaParceiro),
                            if (midia.suportaEpisodios) ...[
                              const SizedBox(height: 8),
                              TemporadasSection(
                                colors: colors,
                                carregando: _carregandoTemporadas,
                                erro: _erroTemporadas,
                                temporadas: _temporadas ?? const [],
                                onToggleEpisodio: _alternarEpisodio,
                                onToggleTemporada: _alternarTemporada,
                                onTentarNovamente: _carregarTemporadas,
                              ),
                              Center(
                                child: TextButton(
                                  onPressed: () => _abrirMarcarTodos(midia),
                                  child: Text('Marcar como assistido',
                                      style: AppText.body(color: colors.accent, fontSize: 12.5, fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ],
                            const Divider(height: 24),
                            _carregandoComentarios
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 24),
                                    child: Center(child: CircularProgressIndicator(color: colors.accent)),
                                  )
                                : _buildComentarios(colors, usuarioAtual),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildFadeDoBanner(colors),
              ],
            ),
          ),
          SafeArea(top: false, child: _buildComposer(colors)),
        ],
      ),
    );
  }

  /// Ícone usado tanto no botão de voltar quanto no de abrir o menu - fundo
  /// escuro translúcido fixo (não as cores do tema), porque flutua sobre uma
  /// imagem de capa arbitrária, não sobre o background normal do app.
  Widget _iconeCircularAppBar(IconData icon) {
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black38),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  /// Altura cheia do banner (2/3 da tela) - compartilhada entre o banner em
  /// si e o espaçador que abre espaço pra ele no topo do conteúdo rolável.
  double _alturaBanner(BuildContext context) => MediaQuery.of(context).size.height * 2 / 3;

  /// Banner full-bleed cobrindo 2/3 da tela. Fica atrás do conteúdo rolável
  /// num Stack (não dentro do próprio scroll) e sobe à metade da velocidade
  /// dele conforme rola - efeito de paralaxe em duas camadas: o conteúdo
  /// cobre o banner progressivamente, mas o banner também desliza pra cima
  /// enquanto isso, em vez de ficar parado feito header fixo. O fade de
  /// transição mora em _buildFadeDoBanner, não aqui - ver o comentário lá.
  Widget _buildBanner(AppColors colors, Midia midia) {
    final altura = _alturaBanner(context);
    return AnimatedBuilder(
      animation: _scrollController,
      builder: (context, child) {
        final offset = _scrollController.hasClients ? _scrollController.offset : 0.0;
        final deslocamento = (offset * 0.5).clamp(0.0, altura);
        return Positioned(
          top: -deslocamento,
          left: 0,
          right: 0,
          height: altura,
          child: child!,
        );
      },
      child: NetworkPoster(url: midia.capaUrl, colors: colors),
    );
  }

  /// Fade de transição entre o banner e o conteúdo - separado do banner de
  /// propósito. Se o gradiente vivesse dentro do banner (que sobe à metade
  /// da velocidade do scroll), ele se desalinharia do topo do bloco opaco de
  /// conteúdo (que sobe a 1x) assim que a rolagem começasse. Em vez disso,
  /// esta faixa acompanha o conteúdo 1-pra-1 - sempre fica bem na costura
  /// entre as duas camadas, seja essa costura sobre o banner ou já sobre o
  /// próprio conteúdo. IgnorePointer porque é só visual, por cima de tudo.
  Widget _buildFadeDoBanner(AppColors colors) {
    final altura = _alturaBanner(context);
    // AnimatedBuilder precisa ficar direto no Stack (sem IgnorePointer por
    // fora): Positioned só posiciona de verdade quando o Stack é o ancestral
    // RenderObjectWidget mais próximo dele. Com algo no meio, o Positioned
    // aplica seus dados no lugar errado e este filho vira "não posicionado",
    // esticando pra tela inteira em vez de ficar confinado à faixa do fade -
    // foi exatamente o branco cobrindo tudo relatado depois do teste no
    // celular. IgnorePointer entra por dentro, só em volta do DecoratedBox.
    return AnimatedBuilder(
      animation: _scrollController,
      builder: (context, child) {
        final offset = _scrollController.hasClients ? _scrollController.offset : 0.0;
        // A costura é onde o conteúdo opaco começa (acompanha o scroll 1x).
        // O fade tem que TERMINAR bem nela, não começar ali - senão a faixa
        // cai dentro do próprio conteúdo (status, nota) e lava as cores por
        // cima em vez de só servir de transição sobre o banner.
        final costura = altura - offset.clamp(0.0, double.infinity);
        return Positioned(
          top: costura - altura * 0.4,
          left: 0,
          right: 0,
          height: altura * 0.4,
          child: child!,
        );
      },
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.background.withValues(alpha: 0), colors.background],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfo(AppColors colors, Midia midia) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(midia.titulo,
              textAlign: TextAlign.start,
              style: AppText.display(color: colors.textPrimary, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(
            [
              tipoMidiaLabel(midia.tipo),
              if (midia.ano != null) '${midia.ano}',
              if (midia.generos.isNotEmpty) midia.generos.join('/'),
            ].join(' • '),
            textAlign: TextAlign.start,
            style: AppText.body(color: colors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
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
            const SizedBox(height: 8),
            _buildSinopse(colors, midia.sinopse!),
          ],
        ],
      ),
    );
  }

  Widget _buildSinopse(AppColors colors, String sinopse) {
    final style = AppText.body(color: colors.textMuted, fontSize: 13, height: 1.3);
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
                textAlign: TextAlign.justify,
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
                // que se reedita a data assistida (ou, numa série, se dispara
                // a confirmação de marcar todos os episódios).
                onTap: isSelected && status != StatusMidia.assistido ? null : () => _aoTocarStatus(midia, status),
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

  Widget _buildComentarios(AppColors colors, Usuario usuarioAtual) {
    final comentarios = _comentarios ?? [];
    if (comentarios.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('Nenhum comentário ainda. Seja o primeiro!',
              style: AppText.body(color: colors.textMuted, fontSize: 12.5)),
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      itemCount: comentarios.length,
      itemBuilder: (context, index) {
        final comentario = comentarios[index];
        final isMeu = comentario.usuario.id == usuarioAtual.id;
        final avatar = UserAvatar(nome: comentario.usuario.nome, avatarUrl: comentario.usuario.avatarUrl, colors: colors, size: 28);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: isMeu ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMeu) ...[avatar, const SizedBox(width: 8)],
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
              if (isMeu) ...[const SizedBox(width: 4), avatar],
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
