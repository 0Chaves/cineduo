import '../models/midia.dart';
import 'api_client.dart';

class MidiaService {
  final ApiClient _api;
  const MidiaService(this._api);

  Future<List<ResultadoBuscaCatalogo>> buscarExterno({required String titulo, required TipoMidia tipo}) async {
    final json = await _api.get(
      '/midias/buscar-externo',
      query: {'titulo': titulo, 'tipo': tipoMidiaToApi(tipo)},
    );
    return (json as List<dynamic>).map((e) => ResultadoBuscaCatalogo.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Midia> adicionarExterno({required OrigemMidia origem, required String idExterno, required TipoMidia tipo}) async {
    final json = await _api.post('/midias/externo', body: {
      'origem': origemMidiaToApi(origem),
      'idExterno': idExterno,
      'tipo': tipoMidiaToApi(tipo),
    });
    return Midia.fromJson(json as Map<String, dynamic>);
  }

  Future<Midia> adicionarManual({
    required TipoMidia tipo,
    required String titulo,
    String? tituloOriginal,
    String? sinopse,
    String? capaUrl,
    int? ano,
    int? duracaoMinutos,
  }) async {
    final json = await _api.post('/midias/manual', body: {
      'tipo': tipoMidiaToApi(tipo),
      'titulo': titulo,
      if (tituloOriginal != null && tituloOriginal.isNotEmpty) 'tituloOriginal': tituloOriginal,
      if (sinopse != null && sinopse.isNotEmpty) 'sinopse': sinopse,
      if (capaUrl != null && capaUrl.isNotEmpty) 'capaUrl': capaUrl,
      if (ano != null) 'ano': ano,
      if (duracaoMinutos != null) 'duracaoMinutos': duracaoMinutos,
    });
    return Midia.fromJson(json as Map<String, dynamic>);
  }

  Future<List<Midia>> listar({StatusMidia? status}) async {
    final json = await _api.get(
      '/midias',
      query: status != null ? {'status': statusMidiaToApi(status)} : null,
    );
    return (json as List<dynamic>).map((e) => Midia.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Midia> buscarPorId(int id) async {
    final json = await _api.get('/midias/$id');
    return Midia.fromJson(json as Map<String, dynamic>);
  }

  Future<Midia> atualizarStatus(int id, StatusMidia status, {DateTime? dataAssistido}) async {
    final json = await _api.patch('/midias/$id/status', body: {
      'status': statusMidiaToApi(status),
      if (dataAssistido != null) 'dataAssistido': dataAssistido.toIso8601String(),
    });
    return Midia.fromJson(json as Map<String, dynamic>);
  }

  Future<void> remover(int id) => _api.delete('/midias/$id');

  Future<Nota> avaliar(int id, int nota) async {
    final json = await _api.put('/midias/$id/notas', body: {'nota': nota});
    return Nota.fromJson(json as Map<String, dynamic>);
  }

  Future<List<Comentario>> listarComentarios(int id) async {
    final json = await _api.get('/midias/$id/comentarios');
    return (json as List<dynamic>).map((e) => Comentario.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Comentario> adicionarComentario(int id, String texto) async {
    final json = await _api.post('/midias/$id/comentarios', body: {'texto': texto});
    return Comentario.fromJson(json as Map<String, dynamic>);
  }

  Future<void> removerComentario(int id, int comentarioId) => _api.delete('/midias/$id/comentarios/$comentarioId');
}
