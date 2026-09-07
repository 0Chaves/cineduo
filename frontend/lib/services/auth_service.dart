import '../models/usuario.dart';
import 'api_client.dart';

class AuthResultado {
  final String token;
  final String refreshToken;
  final Usuario usuario;
  const AuthResultado({required this.token, required this.refreshToken, required this.usuario});
}

class AuthService {
  final ApiClient _api;
  const AuthService(this._api);

  Future<AuthResultado> registrar({required String nome, required String email, required String password}) async {
    final json = await _api.post(
      '/auth/register',
      auth: false,
      body: {'nome': nome, 'email': email, 'password': password},
    );
    return _fromJson(json as Map<String, dynamic>);
  }

  Future<AuthResultado> login({required String email, required String password}) async {
    final json = await _api.post(
      '/auth/login',
      auth: false,
      body: {'email': email, 'password': password},
    );
    return _fromJson(json as Map<String, dynamic>);
  }

  /// Troca um refresh token válido por um novo par de tokens (rotação: o
  /// backend invalida o refresh token usado e emite outro no lugar).
  Future<AuthResultado> renovar(String refreshToken) async {
    final json = await _api.post(
      '/auth/refresh',
      auth: false,
      body: {'refreshToken': refreshToken},
    );
    return _fromJson(json as Map<String, dynamic>);
  }

  Future<void> logout(String refreshToken) async {
    await _api.post('/auth/logout', auth: false, body: {'refreshToken': refreshToken});
  }

  Future<Usuario> obterMe() async {
    final json = await _api.get('/usuario/me');
    return Usuario.fromJson(json as Map<String, dynamic>);
  }

  AuthResultado _fromJson(Map<String, dynamic> json) => AuthResultado(
        token: json['token'] as String,
        refreshToken: json['refreshToken'] as String,
        usuario: Usuario.fromJson(json['usuario']),
      );
}
