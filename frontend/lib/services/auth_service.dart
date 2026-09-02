import '../models/usuario.dart';
import 'api_client.dart';

class AuthResultado {
  final String token;
  final Usuario usuario;
  const AuthResultado({required this.token, required this.usuario});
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
    return AuthResultado(token: json['token'] as String, usuario: Usuario.fromJson(json['usuario']));
  }

  Future<AuthResultado> login({required String email, required String password}) async {
    final json = await _api.post(
      '/auth/login',
      auth: false,
      body: {'email': email, 'password': password},
    );
    return AuthResultado(token: json['token'] as String, usuario: Usuario.fromJson(json['usuario']));
  }

  Future<Usuario> obterMe() async {
    final json = await _api.get('/usuario/me');
    return Usuario.fromJson(json as Map<String, dynamic>);
  }
}
