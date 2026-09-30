/// Espelha o FavoritoResponseDTO - só a referência (id do favorito + id da
/// mídia). O app já tem a mídia inteira carregada em `AppState.midias`, então
/// o resto dos dados (título, capa, ano, tipo) é resolvido cruzando por id em
/// vez de duplicado aqui.
class Favorito {
  final int id;
  final int midiaId;

  const Favorito({required this.id, required this.midiaId});

  factory Favorito.fromJson(Map<String, dynamic> json) {
    return Favorito(
      id: (json['id'] as num).toInt(),
      midiaId: (json['midiaId'] as num).toInt(),
    );
  }
}
