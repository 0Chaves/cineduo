import 'usuario.dart';

/// Espelha o ListaResponseDTO da API.
class Lista {
  final int id;
  final String nome;
  final String codigoConvite;
  final Usuario criadoPor;
  final List<Usuario> membros;
  final String criadoEm;

  const Lista({
    required this.id,
    required this.nome,
    required this.codigoConvite,
    required this.criadoPor,
    required this.membros,
    required this.criadoEm,
  });

  factory Lista.fromJson(Map<String, dynamic> json) {
    return Lista(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String? ?? '',
      codigoConvite: json['codigoConvite'] as String? ?? '',
      criadoPor: Usuario.fromJson(json['criadoPor'] as Map<String, dynamic>),
      membros: (json['membros'] as List<dynamic>? ?? [])
          .map((e) => Usuario.fromJson(e as Map<String, dynamic>))
          .toList(),
      criadoEm: json['criadoEm'] as String? ?? '',
    );
  }
}
