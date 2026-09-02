import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda o token JWT criptografado (Android Keystore via
/// flutter_secure_storage) em vez de texto puro — é uma credencial de
/// autenticação, não uma preferência qualquer.
class TokenStorage {
  static const _chaveToken = 'cineduo_jwt_token';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<String?> read() => _storage.read(key: _chaveToken);

  Future<void> write(String token) => _storage.write(key: _chaveToken, value: token);

  Future<void> clear() => _storage.delete(key: _chaveToken);
}
