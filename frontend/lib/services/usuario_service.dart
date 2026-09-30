import 'dart:io';

import '../models/usuario.dart';
import 'api_client.dart';

class UsuarioService {
  final ApiClient _api;
  const UsuarioService(this._api);

  Future<Usuario> atualizarAvatar(File imagem) async {
    final json = await _api.postMultipart('/usuario/me/avatar', campoArquivo: 'arquivo', arquivo: imagem);
    return Usuario.fromJson(json as Map<String, dynamic>);
  }
}
