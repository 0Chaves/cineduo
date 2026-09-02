import 'dart:convert';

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

  Future<dynamic> get(String path, {Map<String, String>? query, bool auth = true}) async {
    final response = await http.get(_uri(path, query), headers: await _headers(auth: auth));
    return _handle(response);
  }

  Future<dynamic> post(String path, {Object? body, bool auth = true}) async {
    final response = await http.post(
      _uri(path),
      headers: await _headers(auth: auth),
      body: body != null ? jsonEncode(body) : null,
    );
    return _handle(response);
  }

  Future<dynamic> patch(String path, {Object? body}) async {
    final response = await http.patch(
      _uri(path),
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _handle(response);
  }

  Future<dynamic> put(String path, {Object? body}) async {
    final response = await http.put(
      _uri(path),
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _handle(response);
  }

  Future<dynamic> delete(String path) async {
    final response = await http.delete(_uri(path), headers: await _headers());
    return _handle(response);
  }
}
