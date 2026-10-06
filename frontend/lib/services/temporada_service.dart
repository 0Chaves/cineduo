import '../models/midia.dart';
import '../models/temporada.dart';
import 'api_client.dart';

class ResultadoMarcarEpisodio {
  final Episodio episodio;
  final Midia midia;
  const ResultadoMarcarEpisodio({required this.episodio, required this.midia});
}

class ResultadoMarcarTodos {
  final Midia midia;
  final List<Temporada> temporadas;
  const ResultadoMarcarTodos({required this.midia, required this.temporadas});
}

class TemporadaService {
  final ApiClient _api;
  const TemporadaService(this._api);

  Future<List<Temporada>> listar(int midiaId) async {
    final json = await _api.get('/midias/$midiaId/temporadas');
    return (json as List<dynamic>).map((e) => Temporada.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ResultadoMarcarEpisodio> marcarEpisodio(int midiaId, int episodioId, bool assistido) async {
    final json = await _api.patch('/midias/$midiaId/episodios/$episodioId', body: {'assistido': assistido});
    final map = json as Map<String, dynamic>;
    return ResultadoMarcarEpisodio(
      episodio: Episodio.fromJson(map['episodio'] as Map<String, dynamic>),
      midia: Midia.fromJson(map['midia'] as Map<String, dynamic>),
    );
  }

  Future<ResultadoMarcarTodos> marcarTodos(int midiaId, {required bool incluirEspeciais}) async {
    final json = await _api.post(
      '/midias/$midiaId/episodios/marcar-todos',
      query: {'incluirEspeciais': incluirEspeciais.toString()},
    );
    return _resultadoMarcarTodos(json);
  }

  Future<ResultadoMarcarTodos> marcarTemporada(int midiaId, int temporadaId, bool assistido) async {
    final json = await _api.patch('/midias/$midiaId/temporadas/$temporadaId', body: {'assistido': assistido});
    return _resultadoMarcarTodos(json);
  }

  ResultadoMarcarTodos _resultadoMarcarTodos(dynamic json) {
    final map = json as Map<String, dynamic>;
    return ResultadoMarcarTodos(
      midia: Midia.fromJson(map['midia'] as Map<String, dynamic>),
      temporadas: (map['temporadas'] as List<dynamic>).map((e) => Temporada.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
