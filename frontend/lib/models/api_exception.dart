/// Erro vindo da API, já traduzido do formato padrão de erro do backend
/// ({timestamp, status, erro, mensagem, caminho}) pra algo fácil de exibir.
class ApiException implements Exception {
  final int status;
  final String mensagem;

  const ApiException({required this.status, required this.mensagem});

  @override
  String toString() => mensagem;
}
