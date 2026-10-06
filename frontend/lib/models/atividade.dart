import 'midia.dart';
import 'usuario.dart';

/// Espelha o TipoAtividade do backend.
enum TipoAtividade { comentarioAdicionado, midiaAdicionada, midiaStatusAlterada, midiaRemovida }

TipoAtividade tipoAtividadeFromApi(String? value) {
  switch (value) {
    case 'COMENTARIO_ADICIONADO':
      return TipoAtividade.comentarioAdicionado;
    case 'MIDIA_STATUS_ALTERADA':
      return TipoAtividade.midiaStatusAlterada;
    case 'MIDIA_REMOVIDA':
      return TipoAtividade.midiaRemovida;
    case 'MIDIA_ADICIONADA':
    default:
      return TipoAtividade.midiaAdicionada;
  }
}

/// Espelha o AtividadeResponseDTO — um item do feed de notificações da lista.
class Atividade {
  final int id;
  final TipoAtividade tipo;
  final Usuario usuario;
  final String midiaTitulo;
  final int? midiaId;
  final String? comentarioTexto;
  final StatusMidia? statusNovo;
  final String criadoEm;

  const Atividade({
    required this.id,
    required this.tipo,
    required this.usuario,
    required this.midiaTitulo,
    this.midiaId,
    this.comentarioTexto,
    this.statusNovo,
    required this.criadoEm,
  });

  factory Atividade.fromJson(Map<String, dynamic> json) {
    return Atividade(
      id: (json['id'] as num).toInt(),
      tipo: tipoAtividadeFromApi(json['tipo'] as String?),
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      midiaTitulo: json['midiaTitulo'] as String? ?? '',
      midiaId: (json['midiaId'] as num?)?.toInt(),
      comentarioTexto: json['comentarioTexto'] as String?,
      statusNovo: json['statusNovo'] != null ? statusMidiaFromApi(json['statusNovo'] as String?) : null,
      criadoEm: json['criadoEm'] as String? ?? '',
    );
  }
}

/// Tempo relativo estilo Instagram: mostra só a maior unidade que já passou
/// (segundos -> minutos -> horas -> dias -> semanas), nunca combinando duas
/// (ex: "3h", nunca "3h 20min").
String formatarTempoRelativo(String isoDate) {
  // O backend grava `criadoEm` em UTC mas serializa sem sufixo de fuso (é um
  // LocalDateTime cru) - sem o "Z", DateTime.tryParse assumiria o fuso local
  // do aparelho e o cálculo do tempo decorrido ficaria errado sempre que o
  // aparelho não estiver no mesmo fuso do servidor.
  final isoUtc = isoDate.endsWith('Z') ? isoDate : '${isoDate}Z';
  final data = DateTime.tryParse(isoUtc);
  if (data == null) return '';

  var diff = DateTime.now().difference(data);
  if (diff.isNegative) diff = Duration.zero;

  if (diff.inSeconds < 60) return '${diff.inSeconds}s';
  if (diff.inMinutes < 60) return '${diff.inMinutes}min';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return '${diff.inDays ~/ 7}sem';
}
