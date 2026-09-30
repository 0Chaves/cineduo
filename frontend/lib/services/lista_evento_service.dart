import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'token_storage.dart';

/// Evento recebido via SSE de `/listas/eventos`. `tipo` é o nome do evento
/// mandado pelo backend ("midia-atualizada" ou "comentario-atualizado");
/// `midiaId` só vem preenchido nos eventos de comentário.
class ListaEvento {
  final String tipo;
  final int? midiaId;
  const ListaEvento({required this.tipo, this.midiaId});
}

/// Mantém uma conexão SSE aberta com `/listas/eventos` para receber em tempo
/// real as mudanças feitas pelo outro membro da lista (mídia adicionada,
/// status/nota atualizados, comentário novo ou removido). Reconecta sozinho
/// se a conexão cair por instabilidade de rede - sem isso, um soluço de rede
/// deixaria o app "mudo" pro resto da sessão, voltando ao problema original.
class ListaEventoService {
  static const _delayReconexao = Duration(seconds: 3);

  final TokenStorage _tokenStorage;
  ListaEventoService(this._tokenStorage);

  /// Chamado quando a conexão SSE volta com 401 (token de acesso expirado) -
  /// tenta renovar a sessão; se conseguir, a conexão é reaberta com o token
  /// novo. Setado pelo AppState, mesma função usada pelo ApiClient.
  Future<bool> Function()? aoTokenExpirado;

  final _controller = StreamController<ListaEvento>.broadcast();
  Stream<ListaEvento> get eventos => _controller.stream;

  http.Client? _client;
  StreamSubscription<String>? _linhaSubscription;
  bool _encerrado = true;

  Future<void> conectar() async {
    if (!_encerrado) return;
    _encerrado = false;
    await _abrirConexao();
  }

  Future<void> _abrirConexao() async {
    if (_encerrado) return;
    try {
      final token = await _tokenStorage.read();
      if (token == null) return;

      final client = http.Client();
      _client = client;
      final request = http.Request('GET', Uri.parse('$kApiBaseUrl/listas/eventos'))
        ..headers['Authorization'] = 'Bearer $token'
        ..headers['Accept'] = 'text/event-stream';

      final response = await client.send(request);

      if (response.statusCode == 401) {
        _fecharConexaoAtual();
        // Tenta renovar a sessão antes de desistir - sem isso, a conexão em
        // tempo real morria de vez a cada expiração do token de acesso e só
        // voltava se o usuário fechasse e reabrisse o app.
        final renovou = aoTokenExpirado != null && await aoTokenExpirado!();
        if (renovou && !_encerrado) {
          _abrirConexao();
        } else {
          _encerrado = true;
        }
        return;
      }
      if (response.statusCode != 200) {
        _agendarReconexao();
        return;
      }

      String? eventoAtual;
      _linhaSubscription = response.stream.transform(utf8.decoder).transform(const LineSplitter()).listen(
        (linha) {
          if (linha.startsWith('event:')) {
            eventoAtual = linha.substring(6).trim();
          } else if (linha.startsWith('data:')) {
            _processar(eventoAtual, linha.substring(5).trim());
          } else if (linha.isEmpty) {
            eventoAtual = null;
          }
        },
        onError: (_) => _agendarReconexao(),
        onDone: _agendarReconexao,
        cancelOnError: true,
      );
    } catch (_) {
      _agendarReconexao();
    }
  }

  void _processar(String? tipo, String dadosJson) {
    if (tipo == null) return;
    int? midiaId;
    if (dadosJson.isNotEmpty) {
      try {
        final dados = jsonDecode(dadosJson) as Map<String, dynamic>;
        midiaId = (dados['midiaId'] as num?)?.toInt();
      } catch (_) {
        // payload malformado - ignora os dados, mas o evento em si ainda é válido
      }
    }
    _controller.add(ListaEvento(tipo: tipo, midiaId: midiaId));
  }

  void _agendarReconexao() {
    _fecharConexaoAtual();
    if (_encerrado) return;
    Future.delayed(_delayReconexao, _abrirConexao);
  }

  void _fecharConexaoAtual() {
    _linhaSubscription?.cancel();
    _linhaSubscription = null;
    _client?.close();
    _client = null;
  }

  void desconectar() {
    _encerrado = true;
    _fecharConexaoAtual();
  }

  void dispose() {
    desconectar();
    _controller.close();
  }
}
