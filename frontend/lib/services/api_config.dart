/// Endereço base da API. Hoje aponta para o emulador Android (10.0.2.2
/// enxerga o localhost da máquina host, onde a API roda em dev). Para testar
/// num celular físico na mesma rede, troque pelo IP local da máquina
/// (ex: http://192.168.x.x:8080/api); para um backend implantado, pela URL real.
const String kApiBaseUrl = 'http://10.0.2.2:8080/api';
