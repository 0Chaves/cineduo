import '../models/favorito.dart';
import 'api_client.dart';

class FavoritoService {
  final ApiClient _api;
  const FavoritoService(this._api);

  Future<List<Favorito>> listar() async {
    final json = await _api.get('/favoritos');
    return (json as List<dynamic>).map((e) => Favorito.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Favorito> adicionar(int midiaId) async {
    final json = await _api.post('/favoritos', body: {'midiaId': midiaId});
    return Favorito.fromJson(json as Map<String, dynamic>);
  }

  Future<void> remover(int id) => _api.delete('/favoritos/$id');
}
