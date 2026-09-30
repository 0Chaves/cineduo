import '../models/atividade.dart';
import 'api_client.dart';

class AtividadeService {
  final ApiClient _api;
  const AtividadeService(this._api);

  Future<List<Atividade>> listar() async {
    final json = await _api.get('/atividades');
    return (json as List<dynamic>).map((e) => Atividade.fromJson(e as Map<String, dynamic>)).toList();
  }
}
