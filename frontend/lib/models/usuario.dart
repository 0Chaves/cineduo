/// Papel do usuário no sistema (só ADMIN tem alguma diferença hoje, e
/// nenhuma tela do app depende disso além de guardar o valor).
enum UserRole { admin, user }

UserRole userRoleFromApi(String? value) => value == 'ADMIN' ? UserRole.admin : UserRole.user;

/// Espelha o UsuarioResponseDTO da API — é só resposta, nunca enviado de volta.
class Usuario {
  final int id;
  final String nome;
  final String email;
  final UserRole role;
  final bool ativo;
  final String criadoEm;
  final String? avatarUrl;
  final bool primeiroLogin;

  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.role,
    required this.ativo,
    required this.criadoEm,
    this.avatarUrl,
    required this.primeiroLogin,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: userRoleFromApi(json['role'] as String?),
      ativo: json['ativo'] as bool? ?? true,
      criadoEm: json['criadoEm'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      primeiroLogin: json['primeiroLogin'] as bool? ?? true,
    );
  }

  Usuario copyWith({bool? primeiroLogin}) {
    return Usuario(
      id: id,
      nome: nome,
      email: email,
      role: role,
      ativo: ativo,
      criadoEm: criadoEm,
      avatarUrl: avatarUrl,
      primeiroLogin: primeiroLogin ?? this.primeiroLogin,
    );
  }
}
