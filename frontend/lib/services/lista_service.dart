import '../models/api_exception.dart';
import '../models/lista.dart';
import 'api_client.dart';

class ListaService {
  final ApiClient _api;
  const ListaService(this._api);

  Future<Lista> criar(String nome) async {
    final json = await _api.post('/listas', body: {'nome': nome});
    return Lista.fromJson(json as Map<String, dynamic>);
  }

  Future<Lista> entrar(String codigoConvite) async {
    final json = await _api.post('/listas/entrar', body: {'codigoConvite': codigoConvite});
    return Lista.fromJson(json as Map<String, dynamic>);
  }

  /// Devolve null quando o usuário ainda não participa de nenhuma lista
  /// (a API responde 404 nesse caso — não é tratado como erro aqui).
  Future<Lista?> minha() async {
    try {
      final json = await _api.get('/listas/minha');
      return Lista.fromJson(json as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }
}
