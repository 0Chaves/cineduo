import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda o token JWT criptografado (Android Keystore via
/// flutter_secure_storage) em vez de texto puro — é uma credencial de
/// autenticação, não uma preferência qualquer.
class TokenStorage {
  static const _chaveToken = 'cineduo_jwt_token';

  /// Em alguns aparelhos (relatos frequentes em Samsung + Android 13), o
  /// Android invalida a chave do Keystore por trás do flutter_secure_storage
  /// depois da instalação; uma leitura contra essa chave inválida pode nunca
  /// completar nem lançar erro, travando o app indefinidamente em vez de
  /// falhar rápido. O timeout garante que a chamada sempre resolve, e uma
  /// falha de leitura limpa a própria entrada para não repetir o travamento
  /// na próxima tentativa (o usuário só cai de volta na tela de login).
  static const _timeout = Duration(seconds: 5);

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<String?> read() async {
    try {
      return await _storage.read(key: _chaveToken).timeout(_timeout);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> write(String token) => _storage.write(key: _chaveToken, value: token).timeout(_timeout);

  Future<void> clear() async {
    try {
      await _storage.delete(key: _chaveToken).timeout(_timeout);
    } catch (_) {
      // Melhor esforço — se nem apagar funciona, não há mais nada a fazer por aqui além de deixar o app seguir sem sessão por enquanto.
    }
  }
}
