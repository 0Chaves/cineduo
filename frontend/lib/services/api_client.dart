import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/api_exception.dart';
import 'api_config.dart';
import 'token_storage.dart';

/// Centraliza toda chamada HTTP à API: monta a URL, anexa o token, decodifica
/// a resposta e transforma qualquer status fora de 2xx em ApiException.
/// Como o pacote `http` não tem interceptor, todo service reaproveita essa
/// classe em vez de repetir esse trabalho em cada chamada.
class ApiClient {
  final TokenStorage tokenStorage;

  /// Chamado quando uma requisição autenticada volta com 401 - tenta renovar
  /// a sessão a partir do refresh token. Setado pelo AppState (é quem sabe
  /// como renovar e o que fazer se a renovação falhar). Se renovar com
  /// sucesso, a requisição original é repetida uma única vez com o token novo.
  Future<bool> Function()? onUnauthorized;

  ApiClient(this.tokenStorage);

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await tokenStorage.read();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse('$kApiBaseUrl$path').replace(queryParameters: query);
  }

  dynamic _decode(http.Response response) {
    if (response.statusCode == 204 || response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  dynamic _handle(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return _decode(response);
    }
    final corpo = _decode(response);
    final mensagem = (corpo is Map && corpo['mensagem'] is String)
        ? corpo['mensagem'] as String
        : 'Erro inesperado (${response.statusCode}).';
    throw ApiException(status: response.statusCode, mensagem: mensagem);
  }

  /// Envia a requisição e, se ela vier com 401 numa chamada autenticada,
  /// tenta renovar a sessão e repete a chamada original uma única vez com o
  /// token novo (headers são remontados na repetição, então já leem o token
  /// atualizado do storage).
  Future<dynamic> _comRenovacao(bool auth, Future<http.Response> Function() enviar) async {
    final response = await enviar();
    if (response.statusCode != 401 || !auth || onUnauthorized == null) {
      return _handle(response);
    }
    final renovou = await onUnauthorized!();
    if (!renovou) return _handle(response);
    return _handle(await enviar());
  }

  Future<dynamic> get(String path, {Map<String, String>? query, bool auth = true}) {
    return _comRenovacao(auth, () async => http.get(_uri(path, query), headers: await _headers(auth: auth)));
  }

  Future<dynamic> post(String path, {Object? body, Map<String, String>? query, bool auth = true}) {
    return _comRenovacao(
      auth,
      () async => http.post(
        _uri(path, query),
        headers: await _headers(auth: auth),
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<dynamic> patch(String path, {Object? body}) {
    return _comRenovacao(
      true,
      () async => http.patch(_uri(path), headers: await _headers(), body: body != null ? jsonEncode(body) : null),
    );
  }

  Future<dynamic> put(String path, {Object? body}) {
    return _comRenovacao(
      true,
      () async => http.put(_uri(path), headers: await _headers(), body: body != null ? jsonEncode(body) : null),
    );
  }

  Future<dynamic> delete(String path) {
    return _comRenovacao(true, () async => http.delete(_uri(path), headers: await _headers()));
  }

  /// Envio multipart (hoje só usado pro upload de avatar) - não passa pelo
  /// Content-Type: application/json de `_headers`, por isso monta os headers
  /// manualmente em vez de reaproveitá-lo.
  Future<dynamic> postMultipart(String path, {required String campoArquivo, required File arquivo}) {
    return _comRenovacao(true, () async {
      final request = http.MultipartRequest('POST', _uri(path));
      final token = await tokenStorage.read();
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath(campoArquivo, arquivo.path));
      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    });
  }
}
