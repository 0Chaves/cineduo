# CineDuo — Flutter/Dart

Aplicativo mobile (foco Android) do diário de cinema do casal, cliente Flutter
da [API Nossa Lista](../api). Nasceu como port de um protótipo em React +
TypeScript + Tailwind com dados só locais, e hoje é um cliente completo da
API: login/cadastro reais, criação/entrada em lista compartilhada por código
de convite, e sincronização de filmes/séries/animes com o backend.

## Funcionalidades

- **Conta e sessão** — cadastro e login via `AuthService`, token JWT
  persistido com `flutter_secure_storage` (`TokenStorage`) e restaurado
  automaticamente na abertura do app.
- **Lista compartilhada** — criar uma lista ou entrar numa existente por
  código de convite (`ConnectListScreen`), refletido em `Lista`/`ListaService`.
- **Catálogo** — fila / assistindo / assistido / desistimos, avaliação
  individual (1 a 5) e comentários por título, busca por texto, filtro por
  letra inicial e por status, e ordenação (alfabética, nota, recentes).
- **Adicionar título** — busca externa (TMDB/OMDb/AniList, via API) com
  confirmação (`AddMidiaModal`).
- Tema claro/escuro próprio do app ("noir"/"blush", `toggleTheme`), preferência
  salva localmente com `shared_preferences`.

## Como rodar

Pré-requisitos: [Flutter SDK](https://docs.flutter.dev/get-started/install)
instalado, um dispositivo/emulador Android configurado, e a
[API](../api) rodando (por padrão em `http://localhost:8080/api`).

A partir desta pasta (`frontend/`):

```bash
flutter pub get
flutter run
```

> O scaffold do Android (`android/`) já está incluído neste projeto. Na
> primeira execução, o Flutter cria automaticamente o arquivo
> `android/local.properties` apontando para o SDK do Flutter instalado na sua
> máquina — não é preciso criá-lo manualmente.

Se preferir gerar a pasta `ios/` (não incluída, pois o foco pedido é Android),
rode `flutter create --platforms=ios .` dentro desta pasta.

### Apontar para a API

O endereço base da API está em [`lib/services/api_config.dart`](lib/services/api_config.dart)
(`kApiBaseUrl`). O padrão (`http://10.0.2.2:8080/api`) é o endereço que o
emulador Android usa para enxergar o `localhost` da máquina host. Para outro
destino (celular físico na mesma rede, ou a API já implantada em produção),
não precisa editar o arquivo — passe `--dart-define` na hora do build:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.x.x:8080/api
flutter build apk --release --dart-define=API_BASE_URL=https://seu-dominio.com/api
```

### Gerar um APK

**Atenção**: sem `--dart-define=API_BASE_URL=...`, o APK gerado aponta pro
endereço padrão do emulador (`http://10.0.2.2:8080/api`), não pra produção —
ver "Apontar para a API" acima. Pra instalar num celular de verdade contra a
API já implantada:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://SEU_DOMINIO/api
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`.

## Estrutura do projeto

```
lib/
  main.dart                 # entrada do app; AuthGate decide login/conectar lista/home
  models/                   # Usuario, Lista, Midia (+ Nota/Comentario), ApiException
  services/                 # ApiClient (HTTP + JWT), ApiConfig, Auth/Lista/Midia service, TokenStorage
  state/                    # AppState (ChangeNotifier), único ponto de estado global
  theme/                    # cores (noir/blush) e tipografia
  screens/                  # LoginScreen, RegisterScreen, ConnectListScreen, HomeShell
  widgets/                  # componentes de UI (catálogo, cartão/modal de mídia, filtros, etc.)
android/                    # scaffold Android incluído no repositório
```

## Decisões técnicas

- **Gerenciamento de estado:** `provider` + `ChangeNotifier` (`AppState`) —
  um único estado global cobre auth, lista e mídias, sem necessidade de uma
  arquitetura maior para o tamanho do app.
- **Sessão:** token JWT guardado com `flutter_secure_storage` (`TokenStorage`)
  e reenviado pelo `ApiClient` em toda chamada autenticada; falha de rede é
  tratada separadamente de token inválido/expirado (ver comentários em
  `app_state.dart`).
- **Persistência local:** `shared_preferences` só para preferência de tema —
  os dados de lista/mídias vivem na API, não no aparelho.
- **Modais:** `showModalBottomSheet` nativo do Flutter (com arraste, handle e
  animação de entrada padrão do Android).
- **Tipografia:** `google_fonts` (Plus Jakarta Sans para títulos, Inter para
  texto), baixadas na primeira execução e cacheadas localmente pelo pacote.
- **Ícones do app:** placeholders simples (coração vermelho sobre fundo
  escuro) gerados automaticamente — vale substituir por uma arte final antes
  de publicar.

## Possíveis próximos passos

- Ajustes de responsividade fina para tablets (grid já é adaptativo, mas dá
  para revisar espaçamentos/tamanhos de fonte em telas grandes)
- Suporte a tema claro/escuro seguindo o tema do sistema Android (hoje o
  alternador noir/blush é sempre manual)
- Sair de uma lista / trocar de dupla pelo app (a API ainda não expõe isso)
- Upload de foto local em vez de só link direto de imagem
- Testes automatizados (unitários para `AppState` e de widget para as telas
  principais)
