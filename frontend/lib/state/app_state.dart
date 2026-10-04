import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/api_exception.dart';
import '../models/atividade.dart';
import '../models/favorito.dart';
import '../models/lista.dart';
import '../models/midia.dart';
import '../models/temporada.dart';
import '../models/usuario.dart';
import '../services/api_client.dart';
import '../services/atividade_service.dart';
import '../services/auth_service.dart';
import '../services/favorito_service.dart';
import '../services/lista_evento_service.dart';
import '../services/lista_service.dart';
import '../services/midia_service.dart';
import '../services/temporada_service.dart';
import '../services/token_storage.dart';
import '../services/usuario_service.dart';

enum ActiveTab { inicio, historias, atividades, perfil }

/// Tema visual do app (equivalente ao ThemeMode do Flutter, renomeado para
/// não colidir com o ThemeMode nativo).
enum AppThemeMode { noir, blush }

enum SortOption { alphabetical, recentWatched, highestRating, recentlyAdded }

const _kThemeKey = 'cineduo_theme';
const _kEmailLembradoKey = 'cineduo_email_lembrado';
/// Prefixo da marca d'água de "até onde o usuário já viu o feed". A chave leva
/// o id do usuário no fim porque a preferência é do aparelho: sem isso, quem
/// logasse depois herdaria a marca do usuário anterior.
const _kUltimaAtividadeVistaKeyPrefix = 'cineduo_ultima_atividade_vista_';

/// Estado global do app, agora apoiado na API Nossa Lista em vez de dados
/// locais/mock. Continua um único ChangeNotifier via `provider` — não há
/// necessidade de uma arquitetura maior para o tamanho deste app.
class AppState extends ChangeNotifier {
  final TokenStorage _tokenStorage = TokenStorage();
  late final ApiClient _api = ApiClient(_tokenStorage);
  late final AuthService _authService = AuthService(_api);
  late final ListaService _listaService = ListaService(_api);
  late final MidiaService _midiaService = MidiaService(_api);
  late final AtividadeService _atividadeService = AtividadeService(_api);
  late final UsuarioService _usuarioService = UsuarioService(_api);
  late final TemporadaService _temporadaService = TemporadaService(_api);
  late final FavoritoService _favoritoService = FavoritoService(_api);
  late final ListaEventoService _eventoService = ListaEventoService(_tokenStorage);
  StreamSubscription<ListaEvento>? _eventoSubscription;

  /// Emite o id da mídia sempre que um comentário dela é adicionado ou
  /// removido por qualquer membro da lista - o modal de detalhes (que carrega
  /// os comentários por fora deste estado, sob demanda) escuta isso pra se
  /// atualizar em tempo real sem precisar fechar e reabrir.
  final _comentariosAtualizadosController = StreamController<int>.broadcast();
  Stream<int> get comentariosAtualizados => _comentariosAtualizadosController.stream;

  /// Emite o id da mídia sempre que um episódio dela é marcado/desmarcado por
  /// qualquer membro da lista - a tela de detalhes escuta isso pra recarregar
  /// as temporadas em tempo real, mesmo padrão de comentariosAtualizados.
  final _episodiosAtualizadosController = StreamController<int>.broadcast();
  Stream<int> get episodiosAtualizados => _episodiosAtualizadosController.stream;

  Usuario? _usuarioAtual;
  Lista? _minhaLista;
  List<Midia> _midias = [];
  List<Atividade> _atividades = [];
  List<Favorito> _favoritos = [];
  int _ultimaAtividadeVistaId = 0;

  bool _isBootstrapping = true;
  bool _isLoading = false;
  bool _carregandoMinhaLista = false;
  String? _erro;

  AppThemeMode _themeMode = AppThemeMode.noir;
  ActiveTab _activeTab = ActiveTab.inicio;
  String _searchQuery = '';
  StatusMidia _statusFilter = StatusMidia.fila;
  SortOption _sortBy = SortOption.recentlyAdded;
  Set<String> _generoFilter = {};
  TipoMidia? _tipoFilter;

  SharedPreferences? _prefs;

  /// Renovação de token em andamento, compartilhada entre chamadas
  /// concorrentes: o refresh token é de uso único, então se duas chamadas
  /// expirassem ao mesmo tempo e cada uma tentasse renovar por conta própria,
  /// a segunda receberia um token já rotacionado pela primeira e falharia.
  Future<bool>? _renovacaoEmAndamento;

  Usuario? get usuarioAtual => _usuarioAtual;
  Lista? get minhaLista => _minhaLista;
  List<Midia> get midias => List.unmodifiable(_midias);
  List<Atividade> get atividades => List.unmodifiable(_atividades);
  List<Favorito> get favoritos => List.unmodifiable(_favoritos);
  bool get isBootstrapping => _isBootstrapping;
  bool get isLoading => _isLoading;
  bool get carregandoMinhaLista => _carregandoMinhaLista;
  String? get erro => _erro;
  AppThemeMode get themeMode => _themeMode;
  /// E-mail salvo (preferência local pura, sem relação com a sessão/token) —
  /// sobrevive a logout e à expiração do refresh token, para que a tela de
  /// login já venha com o campo preenchido.
  String? get emailLembrado => _prefs?.getString(_kEmailLembradoKey);
  ActiveTab get activeTab => _activeTab;
  String get searchQuery => _searchQuery;
  StatusMidia get statusFilter => _statusFilter;
  SortOption get sortBy => _sortBy;
  Set<String> get generoFilter => _generoFilter;
  TipoMidia? get tipoFilter => _tipoFilter;

  AppState() {
    _api.onUnauthorized = _tentarRenovarToken;
    _eventoService.aoTokenExpirado = _tentarRenovarToken;
    _bootstrap();
  }

  @override
  void dispose() {
    _desconectarEventos();
    _comentariosAtualizadosController.close();
    _episodiosAtualizadosController.close();
    super.dispose();
  }

  void _conectarEventos() {
    _eventoSubscription ??= _eventoService.eventos.listen((evento) {
      switch (evento.tipo) {
        case 'midia-atualizada':
          _atualizarMidiasEmTempoReal();
        case 'comentario-atualizado':
          if (evento.midiaId != null) _comentariosAtualizadosController.add(evento.midiaId!);
        case 'episodios-atualizados':
          if (evento.midiaId != null) _episodiosAtualizadosController.add(evento.midiaId!);
        case 'atividade-criada':
          _atualizarAtividadesEmTempoReal();
      }
    });
    _eventoService.conectar();
  }

  Future<void> _atualizarMidiasEmTempoReal() async {
    await _carregarMidiasSilenciosamente();
    notifyListeners();
  }

  Future<void> _atualizarAtividadesEmTempoReal() async {
    await _carregarAtividadesSilenciosamente();
    // Com a aba aberta o usuário está vendo a atividade chegar, então ela já
    // nasce vista - o badge não deve piscar no ícone embaixo dele.
    if (_activeTab == ActiveTab.atividades) _marcarAtividadesComoVistas();
    notifyListeners();
  }

  void _desconectarEventos() {
    _eventoSubscription?.cancel();
    _eventoSubscription = null;
    _eventoService.desconectar();
  }

  Future<void> _bootstrap() async {
    _prefs = await SharedPreferences.getInstance();
    final themeStr = _prefs?.getString(_kThemeKey);
    _themeMode = themeStr == 'blush' ? AppThemeMode.blush : AppThemeMode.noir;

    final token = await _tokenStorage.read();
    if (token != null) {
      try {
        _usuarioAtual = await _authService.obterMe();
        _carregarUltimaAtividadeVista();
        if (!_usuarioAtual!.primeiroLogin) {
          await carregarMinhaLista();
        }
      } on ApiException {
        // Servidor confirmou que o token é inválido/expirado.
        await _tokenStorage.clear();
        _usuarioAtual = null;
      } catch (_) {
        // Falha de rede/conexão (ex: a API ainda não subiu, ou está fora do
        // ar) - não é o mesmo que um token inválido, então não apagamos o
        // token guardado. Sem isso, qualquer erro aqui além de ApiException
        // travava _isBootstrapping em true para sempre (loading infinito).
        _usuarioAtual = null;
      }
    }

    _isBootstrapping = false;
    notifyListeners();
  }

  /// Busca a lista do usuário e, se conseguir, tudo que depende dela (mídias,
  /// atividades, favoritos, eventos em tempo real). Quem decide SE o usuário
  /// tem lista é a flag `primeiroLogin` (ver AuthGate) - uma falha aqui não
  /// significa mais "não tem lista", só "não deu pra carregar agora"; a tela
  /// correspondente mostra um retry em vez de cair na tela de criar lista.
  Future<void> carregarMinhaLista() async {
    _carregandoMinhaLista = true;
    notifyListeners();
    try {
      _minhaLista = await _listaService.minha();
      if (_minhaLista != null) {
        await _carregarMidiasSilenciosamente();
        await _carregarAtividadesSilenciosamente();
        await _carregarFavoritosSilenciosamente();
        _conectarEventos();
      }
    } catch (_) {
      _minhaLista = null;
    } finally {
      _carregandoMinhaLista = false;
      notifyListeners();
    }
  }

  Future<T?> _executar<T>(Future<T> Function() acao) async {
    _isLoading = true;
    _erro = null;
    notifyListeners();
    try {
      final resultado = await acao();
      return resultado;
    } on ApiException catch (e) {
      _erro = e.mensagem;
      return null;
    } catch (_) {
      // Falha de rede (backend fora do ar, timeout, etc.) - sem isso, o erro
      // escapava sem tratamento e a ação falhava silenciosamente, sem avisar
      // o usuário (o `finally` abaixo sempre roda, então isLoading não travava,
      // mas nada aparecia na tela explicando o que aconteceu).
      _erro = 'Não foi possível conectar ao servidor. Verifique sua conexão e tente novamente.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---- Auth ----

  /// Chamado pelo ApiClient e pelo ListaEventoService quando uma chamada
  /// autenticada volta com 401 - tenta trocar o refresh token guardado por um
  /// par novo de tokens. Se conseguir, quem chamou repete a operação
  /// original; se não, a sessão local é encerrada e o usuário cai de volta na
  /// tela de login.
  Future<bool> _tentarRenovarToken() {
    return _renovacaoEmAndamento ??= _renovarToken().whenComplete(() => _renovacaoEmAndamento = null);
  }

  Future<bool> _renovarToken() async {
    final refreshToken = await _tokenStorage.readRefresh();
    if (refreshToken == null) return false;
    try {
      final resultado = await _authService.renovar(refreshToken);
      await _tokenStorage.write(resultado.token);
      await _tokenStorage.writeRefresh(resultado.refreshToken);
      return true;
    } catch (_) {
      await _encerrarSessaoLocalmente();
      return false;
    }
  }

  Future<void> _encerrarSessaoLocalmente() async {
    _desconectarEventos();
    await _tokenStorage.clear();
    _usuarioAtual = null;
    _minhaLista = null;
    _midias = [];
    _atividades = [];
    _favoritos = [];
    _ultimaAtividadeVistaId = 0;
    _aguardandoConfirmacaoConvite = false;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    final resultado = await _executar(() => _authService.login(email: email, password: password));
    if (resultado == null) return false;
    await _tokenStorage.write(resultado.token);
    await _tokenStorage.writeRefresh(resultado.refreshToken);
    _usuarioAtual = resultado.usuario;
    _carregarUltimaAtividadeVista();
    // Notifica já com o usuário definido - a AuthGate decide entre tela de
    // criar lista e catálogo pela flag primeiroLogin, sem esperar o fetch da
    // lista abaixo (que só serve pra carregar os DADOS de quem já tem uma).
    notifyListeners();
    if (!resultado.usuario.primeiroLogin) {
      await carregarMinhaLista();
    }
    return true;
  }

  Future<bool> registrar({required String nome, required String email, required String password}) async {
    final resultado = await _executar(() => _authService.registrar(nome: nome, email: email, password: password));
    if (resultado == null) return false;
    await _tokenStorage.write(resultado.token);
    await _tokenStorage.writeRefresh(resultado.refreshToken);
    _usuarioAtual = resultado.usuario;
    _minhaLista = null;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStorage.readRefresh();
    if (refreshToken != null) {
      try {
        await _authService.logout(refreshToken);
      } catch (_) {
        // Melhor esforço - mesmo com a API fora do ar, o usuário precisa
        // conseguir sair localmente. O refresh token só fica órfão no
        // servidor até expirar sozinho.
      }
    }
    await _encerrarSessaoLocalmente();
  }

  Future<bool> atualizarAvatar(File imagem) async {
    final usuarioAtualizado = await _executar(() => _usuarioService.atualizarAvatar(imagem));
    if (usuarioAtualizado == null) return false;
    _usuarioAtual = usuarioAtualizado;
    notifyListeners();
    return true;
  }

  // ---- Lista ----

  /// Ao criar uma lista, ficamos com o código de convite pra mostrar antes de
  /// ir pra home - por isso `minhaLista` já vem preenchido mas
  /// `aguardandoConfirmacaoConvite` continua true até o usuário confirmar que
  /// já viu/copiou o código (ver ConnectListScreen e confirmarConvite()).
  bool _aguardandoConfirmacaoConvite = false;
  bool get aguardandoConfirmacaoConvite => _aguardandoConfirmacaoConvite;

  Future<bool> criarLista(String nome) async {
    final lista = await _executar(() => _listaService.criar(nome));
    if (lista == null) return false;
    _minhaLista = lista;
    _aguardandoConfirmacaoConvite = true;
    // O backend já virou a flag no banco (ver ListaService.criarLista) - isso
    // só espelha localmente, já que a resposta aqui é a lista, não o usuário
    // atualizado. Sem isso, a AuthGate ainda leria primeiroLogin=true e
    // voltaria pra tela de criar lista ao confirmar o convite.
    if (_usuarioAtual != null) _usuarioAtual = _usuarioAtual!.copyWith(primeiroLogin: false);
    _conectarEventos();
    notifyListeners();
    return true;
  }

  void confirmarConvite() {
    _aguardandoConfirmacaoConvite = false;
    notifyListeners();
  }

  Future<bool> entrarNaLista(String codigoConvite) async {
    final lista = await _executar(() => _listaService.entrar(codigoConvite));
    if (lista == null) return false;
    _minhaLista = lista;
    if (_usuarioAtual != null) _usuarioAtual = _usuarioAtual!.copyWith(primeiroLogin: false);
    _conectarEventos();
    await _carregarMidiasSilenciosamente();
    await _carregarAtividadesSilenciosamente();
    await _carregarFavoritosSilenciosamente();
    notifyListeners();
    return true;
  }

  // ---- Mídias ----

  Future<void> _carregarMidiasSilenciosamente() async {
    try {
      _midias = await _midiaService.listar();
    } catch (_) {
      _midias = [];
    }
  }

  Future<void> carregarMidias() async {
    final resultado = await _executar(() => _midiaService.listar());
    if (resultado != null) _midias = resultado;
  }

  Future<List<ResultadoBuscaCatalogo>?> buscarExterno({required String titulo}) {
    return _executar(() => _midiaService.buscarExterno(titulo: titulo));
  }

  Future<bool> adicionarMidiaExterna({required OrigemMidia origem, required String idExterno, required TipoMidia tipo}) async {
    final midia = await _executar(() => _midiaService.adicionarExterno(origem: origem, idExterno: idExterno, tipo: tipo));
    if (midia == null) return false;
    _midias = [midia, ..._midias];
    notifyListeners();
    return true;
  }

  Future<bool> atualizarStatusMidia(int id, StatusMidia status, {DateTime? dataAssistido}) async {
    final atualizada = await _executar(() => _midiaService.atualizarStatus(id, status, dataAssistido: dataAssistido));
    if (atualizada == null) return false;
    _midias = _midias.map((m) => m.id == id ? atualizada : m).toList();
    notifyListeners();
    return true;
  }

  Future<bool> removerMidia(int id) async {
    final ok = await _executar(() async {
      await _midiaService.remover(id);
      return true;
    });
    if (ok != true) return false;
    _midias = _midias.where((m) => m.id != id).toList();
    notifyListeners();
    return true;
  }

  Future<bool> avaliarMidia(int id, int nota) async {
    final novaNota = await _executar(() => _midiaService.avaliar(id, nota));
    if (novaNota == null) return false;
    _midias = _midias.map((m) {
      if (m.id != id) return m;
      final outrasNotas = m.notas.where((n) => n.usuario.id != novaNota.usuario.id).toList();
      return m.copyWith(notas: [...outrasNotas, novaNota]);
    }).toList();
    notifyListeners();
    return true;
  }

  // ---- Temporadas / episódios ----

  Future<List<Temporada>?> listarTemporadas(int midiaId) => _executar(() => _temporadaService.listar(midiaId));

  Future<Episodio?> marcarEpisodio(int midiaId, int episodioId, bool assistido) async {
    final resultado = await _executar(() => _temporadaService.marcarEpisodio(midiaId, episodioId, assistido));
    if (resultado == null) return null;
    _midias = _midias.map((m) => m.id == midiaId ? resultado.midia : m).toList();
    notifyListeners();
    return resultado.episodio;
  }

  Future<List<Temporada>?> marcarTodosEpisodios(int midiaId, {required bool incluirEspeciais}) async {
    final resultado = await _executar(() => _temporadaService.marcarTodos(midiaId, incluirEspeciais: incluirEspeciais));
    if (resultado == null) return null;
    _midias = _midias.map((m) => m.id == midiaId ? resultado.midia : m).toList();
    notifyListeners();
    return resultado.temporadas;
  }

  Future<List<Temporada>?> marcarTemporada(int midiaId, int temporadaId, bool assistido) async {
    final resultado = await _executar(() => _temporadaService.marcarTemporada(midiaId, temporadaId, assistido));
    if (resultado == null) return null;
    _midias = _midias.map((m) => m.id == midiaId ? resultado.midia : m).toList();
    notifyListeners();
    return resultado.temporadas;
  }

  // ---- Favoritos ----

  Future<bool> adicionarFavorito(int midiaId) async {
    final favorito = await _executar(() => _favoritoService.adicionar(midiaId));
    if (favorito == null) return false;
    _favoritos = [..._favoritos, favorito];
    notifyListeners();
    return true;
  }

  Future<bool> removerFavorito(int favoritoId) async {
    final ok = await _executar(() async {
      await _favoritoService.remover(favoritoId);
      return true;
    });
    if (ok != true) return false;
    _favoritos = _favoritos.where((f) => f.id != favoritoId).toList();
    notifyListeners();
    return true;
  }

  // ---- Atividades ----

  Future<void> _carregarAtividadesSilenciosamente() async {
    try {
      _atividades = await _atividadeService.listar();
    } catch (_) {
      _atividades = [];
    }
  }

  Future<void> _carregarFavoritosSilenciosamente() async {
    try {
      _favoritos = await _favoritoService.listar();
    } catch (_) {
      _favoritos = [];
    }
  }

  Future<void> carregarAtividades() async {
    final resultado = await _executar(() => _atividadeService.listar());
    if (resultado != null) _atividades = resultado;
  }

  /// Quantas atividades chegaram desde a última visita à aba Atividades. As
  /// ações do próprio usuário ficam de fora: ele acabou de fazê-las, então não
  /// são novidade para ele.
  int get atividadesNaoVistas {
    final meuId = _usuarioAtual?.id;
    return _atividades.where((a) => a.id > _ultimaAtividadeVistaId && a.usuario.id != meuId).length;
  }

  void _carregarUltimaAtividadeVista() {
    final usuarioId = _usuarioAtual?.id;
    _ultimaAtividadeVistaId = usuarioId == null ? 0 : (_prefs?.getInt('$_kUltimaAtividadeVistaKeyPrefix$usuarioId') ?? 0);
  }

  void _marcarAtividadesComoVistas() {
    final usuarioId = _usuarioAtual?.id;
    if (usuarioId == null) return;
    final maiorId = _atividades.fold<int>(0, (maior, a) => a.id > maior ? a.id : maior);
    if (maiorId <= _ultimaAtividadeVistaId) return;
    _ultimaAtividadeVistaId = maiorId;
    _prefs?.setInt('$_kUltimaAtividadeVistaKeyPrefix$usuarioId', maiorId);
  }

  Future<List<Comentario>?> listarComentarios(int id) => _executar(() => _midiaService.listarComentarios(id));

  Future<Comentario?> adicionarComentario(int id, String texto) => _executar(() => _midiaService.adicionarComentario(id, texto));

  Future<bool> removerComentario(int id, int comentarioId) async {
    final ok = await _executar(() async {
      await _midiaService.removerComentario(id, comentarioId);
      return true;
    });
    return ok == true;
  }

  /// Chamado pela tela de login ao marcar/desmarcar "lembrar meu e-mail".
  /// `null` apaga o e-mail salvo.
  Future<void> definirEmailLembrado(String? email) async {
    if (email == null || email.trim().isEmpty) {
      await _prefs?.remove(_kEmailLembradoKey);
    } else {
      await _prefs?.setString(_kEmailLembradoKey, email.trim());
    }
  }

  // ---- Tema (preferência local pura, sem relação com a API) ----

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == AppThemeMode.noir ? AppThemeMode.blush : AppThemeMode.noir;
    await _prefs?.setString(_kThemeKey, _themeMode == AppThemeMode.blush ? 'blush' : 'noir');
    notifyListeners();
  }

  // ---- Navegação / filtros (estado de UI pura) ----

  void setActiveTab(ActiveTab tab) {
    _activeTab = tab;
    if (tab == ActiveTab.atividades) _marcarAtividadesComoVistas();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(StatusMidia status) {
    _statusFilter = status;
    notifyListeners();
  }

  void setSortBy(SortOption sort) {
    _sortBy = sort;
    notifyListeners();
  }

  /// Vazio = mostra tudo (nenhum gênero marcado por padrão). Não-vazio filtra
  /// por OR - basta a mídia ter um dos gêneros marcados.
  void setGenreFilter(Set<String> generos) {
    _generoFilter = generos;
    notifyListeners();
  }

  /// Nulo = mostra todos os tipos (nenhum marcado por padrão, único select -
  /// marcar outro tipo troca a seleção, marcar o já selecionado de novo limpa).
  void setTipoFilter(TipoMidia? tipo) {
    _tipoFilter = tipo;
    notifyListeners();
  }

  // ---- Dados derivados ----

  Map<StatusMidia, int> get totalCounts => {
        for (final status in StatusMidia.values) status: _midias.where((m) => m.status == status).length,
      };

  /// Soma a duração (em minutos) de tudo já assistido. Séries/animes contam
  /// pelos episódios individualmente marcados (inclusive progresso parcial de
  /// uma série ainda "Assistindo") - não pela duração de 1 episódio × mídia
  /// inteira, que sempre subestimava o total de uma série/anime completo.
  /// Filmes e mídia manual (sem tracking de episódio) continuam somando a
  /// duração total só quando o status é "Assistido".
  int get minutosAssistidosTotais => _midias.fold(0, (soma, m) {
        if (m.suportaEpisodios) return soma + m.minutosEpisodiosAssistidos;
        return soma + (m.status == StatusMidia.assistido ? (m.duracaoMinutos ?? 0) : 0);
      });

  int get totalMidiasAssistidas => totalCounts[StatusMidia.assistido] ?? 0;

  /// Gênero com mais ocorrências entre as mídias assistidas (conta uma vez
  /// por gênero por mídia, mídias com vários gêneros contam em cada um).
  /// Nulo se nenhuma mídia assistida tiver gênero.
  String? get generoMaisAssistido {
    final contagem = <String, int>{};
    for (final midia in _midias.where((m) => m.status == StatusMidia.assistido)) {
      for (final genero in midia.generos) {
        contagem[genero] = (contagem[genero] ?? 0) + 1;
      }
    }
    if (contagem.isEmpty) return null;
    return contagem.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  /// O outro membro da lista (a "dupla") - null se a lista ainda não tiver
  /// um segundo membro.
  Usuario? get parceiro {
    if (_minhaLista == null || _usuarioAtual == null) return null;
    for (final membro in _minhaLista!.membros) {
      if (membro.id != _usuarioAtual!.id) return membro;
    }
    return null;
  }

  /// Mídia usada como capa do perfil: a mais recentemente assistida.
  Midia? get midiaCapaPerfil {
    final assistidas = _midias.where((m) => m.status == StatusMidia.assistido).toList()
      ..sort((a, b) => (b.dataAssistido ?? '').compareTo(a.dataAssistido ?? ''));
    return assistidas.isNotEmpty ? assistidas.first : null;
  }

  /// Favoritos do usuário atual de um tipo (filme/série/anime), na ordem em
  /// que foram adicionados - cruza Favorito.midiaId com `_midias` porque o
  /// backend só manda a referência, não os dados da mídia duplicados.
  List<Midia> favoritosPorTipo(TipoMidia tipo) {
    return _favoritos
        .map((f) => _midias.where((m) => m.id == f.midiaId).firstOrNull)
        .whereType<Midia>()
        .where((m) => m.tipo == tipo)
        .toList();
  }

  /// Mídias que o usuário pode favoritar num carrossel de um tipo: já
  /// assistidas (regra do backend) e ainda não favoritadas.
  List<Midia> midiasElegiveisParaFavoritar(TipoMidia tipo) {
    final jaFavoritados = _favoritos.map((f) => f.midiaId).toSet();
    return _midias.where((m) => m.tipo == tipo && m.status == StatusMidia.assistido && !jaFavoritados.contains(m.id)).toList();
  }

  List<Midia> get filteredMidias {
    var resultado = _midias.where((midia) {
      if (midia.status != _statusFilter) return false;
      if (_searchQuery.trim().isNotEmpty) {
        if (!midia.titulo.toLowerCase().contains(_searchQuery.toLowerCase())) return false;
      }
      if (_tipoFilter != null && midia.tipo != _tipoFilter) return false;
      if (_generoFilter.isNotEmpty && !_generoFilter.any(midia.generos.contains)) return false;
      return true;
    }).toList();

    resultado.sort((a, b) {
      switch (_sortBy) {
        case SortOption.alphabetical:
          return a.titulo.compareTo(b.titulo);
        case SortOption.highestRating:
          final notaA = _usuarioAtual != null ? a.notaDe(_usuarioAtual!.id)?.nota ?? -1 : -1;
          final notaB = _usuarioAtual != null ? b.notaDe(_usuarioAtual!.id)?.nota ?? -1 : -1;
          return notaB.compareTo(notaA);
        case SortOption.recentWatched:
          return (b.dataAssistido ?? '').compareTo(a.dataAssistido ?? '');
        case SortOption.recentlyAdded:
          return b.criadoEm.compareTo(a.criadoEm);
      }
    });

    return resultado;
  }
}
