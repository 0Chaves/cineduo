import 'usuario.dart';

enum TipoMidia { filme, serie, anime }

String tipoMidiaToApi(TipoMidia tipo) => tipo.name.toUpperCase();

TipoMidia tipoMidiaFromApi(String? value) {
  return TipoMidia.values.firstWhere(
    (t) => t.name.toUpperCase() == value,
    orElse: () => TipoMidia.filme,
  );
}

String tipoMidiaLabel(TipoMidia tipo) {
  switch (tipo) {
    case TipoMidia.filme:
      return 'Filme';
    case TipoMidia.serie:
      return 'Série';
    case TipoMidia.anime:
      return 'Anime';
  }
}

enum StatusMidia { fila, assistindo, assistido, desistido }

String statusMidiaToApi(StatusMidia status) => status.name.toUpperCase();

StatusMidia statusMidiaFromApi(String? value) {
  return StatusMidia.values.firstWhere(
    (s) => s.name.toUpperCase() == value,
    orElse: () => StatusMidia.fila,
  );
}

String statusMidiaLabel(StatusMidia status) {
  switch (status) {
    case StatusMidia.fila:
      return 'Fila';
    case StatusMidia.assistindo:
      return 'Assistindo';
    case StatusMidia.assistido:
      return 'Assistido';
    case StatusMidia.desistido:
      return 'Desistido';
  }
}

/// Vocabulário fechado mirrorado à mão do backend (ver migration V17) -
/// mesmo espírito de TipoMidia/StatusMidia serem mirrorados aqui, não
/// buscados de um endpoint. Usado pelas opções do filtro de gênero.
const List<String> todosOsGeneros = [
  'Ação',
  'Animação',
  'Aventura',
  'Comédia',
  'Crime',
  'Documentário',
  'Drama',
  'Fantasia',
  'Faroeste',
  'Ficção científica',
  'Guerra',
  'Mistério',
  'Música',
  'Reality',
  'Romance',
  'Terror',
  'Thriller',
];

enum OrigemMidia { manual, tmdb }

String origemMidiaToApi(OrigemMidia origem) => origem.name.toUpperCase();

OrigemMidia origemMidiaFromApi(String? value) {
  return OrigemMidia.values.firstWhere(
    (o) => o.name.toUpperCase() == value,
    orElse: () => OrigemMidia.manual,
  );
}

const Map<int, String> _notaEmojis = {1: '🤢', 2: '🫤', 3: '😀', 4: '😁', 5: '😍'};
const Map<int, String> _notaRotulos = {
  1: 'Horrível',
  2: 'Não gostei',
  3: 'Gostei',
  4: 'Gostei Muito',
  5: 'Amei',
};

/// Emoji correspondente a uma nota de 1 a 5 (a nota continua numérica no
/// backend - isso é só a representação visual escolhida pro app).
String notaEmoji(int nota) => _notaEmojis[nota] ?? '❓';

String notaRotulo(int nota) => _notaRotulos[nota] ?? '';

/// Espelha o NotaResponseDTO — a nota individual (1-5) de um usuário pra uma mídia.
class Nota {
  final int id;
  final Usuario usuario;
  final int nota;
  final String atualizadoEm;

  const Nota({required this.id, required this.usuario, required this.nota, required this.atualizadoEm});

  factory Nota.fromJson(Map<String, dynamic> json) {
    return Nota(
      id: (json['id'] as num).toInt(),
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      nota: (json['nota'] as num).toInt(),
      atualizadoEm: json['atualizadoEm'] as String? ?? '',
    );
  }
}

/// Espelha o ComentarioResponseDTO.
class Comentario {
  final int id;
  final Usuario usuario;
  final String texto;
  final String criadoEm;

  const Comentario({required this.id, required this.usuario, required this.texto, required this.criadoEm});

  factory Comentario.fromJson(Map<String, dynamic> json) {
    return Comentario(
      id: (json['id'] as num).toInt(),
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      texto: json['texto'] as String? ?? '',
      criadoEm: json['criadoEm'] as String? ?? '',
    );
  }
}

/// Espelha o MidiaResponseDTO — um filme/série/anime já salvo na lista.
class Midia {
  final int id;
  final TipoMidia tipo;
  final String titulo;
  final String? tituloOriginal;
  final String? sinopse;
  final String? capaUrl;
  final int? ano;
  final int? duracaoMinutos;
  final StatusMidia status;
  final String? dataAssistido;
  final OrigemMidia origem;
  final String? idExterno;
  final Usuario adicionadoPor;
  final List<Nota> notas;
  final int minutosEpisodiosAssistidos;
  final String criadoEm;
  final List<String> generos;

  const Midia({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.tituloOriginal,
    this.sinopse,
    this.capaUrl,
    this.ano,
    this.duracaoMinutos,
    required this.status,
    this.dataAssistido,
    required this.origem,
    this.idExterno,
    required this.adicionadoPor,
    required this.notas,
    this.minutosEpisodiosAssistidos = 0,
    required this.criadoEm,
    this.generos = const [],
  });

  /// MANUAL nunca tem tracking de episódio; filme nunca tem, independente da origem.
  bool get suportaEpisodios => tipo != TipoMidia.filme && origem != OrigemMidia.manual;

  factory Midia.fromJson(Map<String, dynamic> json) {
    return Midia(
      id: (json['id'] as num).toInt(),
      tipo: tipoMidiaFromApi(json['tipo'] as String?),
      titulo: json['titulo'] as String? ?? '',
      tituloOriginal: json['tituloOriginal'] as String?,
      sinopse: json['sinopse'] as String?,
      capaUrl: json['capaUrl'] as String?,
      ano: (json['ano'] as num?)?.toInt(),
      duracaoMinutos: (json['duracaoMinutos'] as num?)?.toInt(),
      status: statusMidiaFromApi(json['status'] as String?),
      dataAssistido: json['dataAssistido'] as String?,
      origem: origemMidiaFromApi(json['origem'] as String?),
      idExterno: json['idExterno'] as String?,
      adicionadoPor: Usuario.fromJson(json['adicionadoPor'] as Map<String, dynamic>),
      notas: (json['notas'] as List<dynamic>? ?? []).map((e) => Nota.fromJson(e as Map<String, dynamic>)).toList(),
      minutosEpisodiosAssistidos: (json['minutosEpisodiosAssistidos'] as num?)?.toInt() ?? 0,
      criadoEm: json['criadoEm'] as String? ?? '',
      generos: (json['generos'] as List<dynamic>? ?? []).map((e) => e as String).toList(),
    );
  }

  /// Nota do usuário com esse id, se ele já avaliou essa mídia.
  Nota? notaDe(int usuarioId) {
    for (final nota in notas) {
      if (nota.usuario.id == usuarioId) return nota;
    }
    return null;
  }

  Midia copyWith({StatusMidia? status, String? dataAssistido, bool clearDataAssistido = false, List<Nota>? notas}) {
    return Midia(
      id: id,
      tipo: tipo,
      titulo: titulo,
      tituloOriginal: tituloOriginal,
      sinopse: sinopse,
      capaUrl: capaUrl,
      ano: ano,
      duracaoMinutos: duracaoMinutos,
      status: status ?? this.status,
      dataAssistido: clearDataAssistido ? null : (dataAssistido ?? this.dataAssistido),
      origem: origem,
      idExterno: idExterno,
      adicionadoPor: adicionadoPor,
      notas: notas ?? this.notas,
      minutosEpisodiosAssistidos: minutosEpisodiosAssistidos,
      criadoEm: criadoEm,
      generos: generos,
    );
  }
}

/// Espelha o ResultadoBuscaCatalogoDTO — um candidato da busca externa, ainda
/// não persistido (por isso não tem id/status/notas como Midia).
class ResultadoBuscaCatalogo {
  final OrigemMidia origem;
  final String idExterno;
  final TipoMidia tipo;
  final String titulo;
  final String? tituloOriginal;
  final String? sinopse;
  final String? capaUrl;
  final int? ano;

  const ResultadoBuscaCatalogo({
    required this.origem,
    required this.idExterno,
    required this.tipo,
    required this.titulo,
    this.tituloOriginal,
    this.sinopse,
    this.capaUrl,
    this.ano,
  });

  factory ResultadoBuscaCatalogo.fromJson(Map<String, dynamic> json) {
    return ResultadoBuscaCatalogo(
      origem: origemMidiaFromApi(json['origem'] as String?),
      idExterno: json['idExterno'] as String? ?? '',
      tipo: tipoMidiaFromApi(json['tipo'] as String?),
      titulo: json['titulo'] as String? ?? '',
      tituloOriginal: json['tituloOriginal'] as String?,
      sinopse: json['sinopse'] as String?,
      capaUrl: json['capaUrl'] as String?,
      ano: (json['ano'] as num?)?.toInt(),
    );
  }
}
