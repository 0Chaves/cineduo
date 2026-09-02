/// Endereço base da API. Por padrão aponta para o emulador Android (10.0.2.2
/// enxerga o localhost da máquina host, onde a API roda em dev).
///
/// Para apontar para outro endereço (celular físico na mesma rede, ou a API
/// em produção) sem editar este arquivo, sobrescreva no momento do build/run
/// com `--dart-define`:
///
/// ```bash
/// flutter run --dart-define=API_BASE_URL=http://192.168.x.x:8080/api
/// flutter build apk --release --dart-define=API_BASE_URL=https://seu-dominio.com/api
/// ```
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080/api',
);
