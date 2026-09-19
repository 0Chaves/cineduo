/// Espelha o EpisodioResponseDTO.
class Episodio {
  final int id;
  final int numero;
  final String? titulo;
  final String? dataExibicao; // ISO yyyy-MM-dd, pode ser null
  final int? duracaoMinutos;
  final String? capaUrl;
  final bool assistido;
  final String? dataAssistido;

  const Episodio({
    required this.id,
    required this.numero,
    this.titulo,
    this.dataExibicao,
    this.duracaoMinutos,
    this.capaUrl,
    required this.assistido,
    this.dataAssistido,
  });

  factory Episodio.fromJson(Map<String, dynamic> json) {
    return Episodio(
      id: (json['id'] as num).toInt(),
      numero: (json['numero'] as num).toInt(),
      titulo: json['titulo'] as String?,
      dataExibicao: json['dataExibicao'] as String?,
      duracaoMinutos: (json['duracaoMinutos'] as num?)?.toInt(),
      capaUrl: json['capaUrl'] as String?,
      assistido: json['assistido'] as bool? ?? false,
      dataAssistido: json['dataAssistido'] as String?,
    );
  }
}

/// Espelha o TemporadaResponseDTO.
class Temporada {
  final int id;
  final int numero;
  final String? nome;
  final List<Episodio> episodios;

  const Temporada({required this.id, required this.numero, this.nome, required this.episodios});

  factory Temporada.fromJson(Map<String, dynamic> json) {
    return Temporada(
      id: (json['id'] as num).toInt(),
      numero: (json['numero'] as num).toInt(),
      nome: json['nome'] as String?,
      episodios: (json['episodios'] as List<dynamic>? ?? [])
          .map((e) => Episodio.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  int get totalAssistidos => episodios.where((e) => e.assistido).length;

  String get rotulo {
    if (nome != null && nome!.trim().isNotEmpty) return nome!;
    return numero == 0 ? 'Especiais' : 'Temporada $numero';
  }
}
