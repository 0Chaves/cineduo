# CineDuo — Flutter/Dart

Aplicativo mobile (foco Android) do diário de cinema do casal, portado da
versão original em React + TypeScript + Tailwind (pasta `cineduo.zip`) para
**Flutter/Dart**.

## O que foi portado

| Original (React/TSX) | Flutter/Dart |
|---|---|
| `types.ts` | `lib/models/movie.dart`, `lib/models/couple_profile.dart` |
| `data/initialData.ts` | `lib/data/initial_data.dart` |
| `App.tsx` (estado + localStorage) | `lib/state/app_state.dart` (`ChangeNotifier` + `SharedPreferences`) |
| `App.tsx` (shell/layout) | `lib/screens/home_shell.dart` |
| `LoginScreen.tsx` | `lib/screens/login_screen.dart` |
| `Header.tsx` | `lib/widgets/cine_header.dart` |
| `MovieCard.tsx` | `lib/widgets/movie_card.dart` |
| `BottomNavigation.tsx` | `lib/widgets/bottom_navigation.dart` |
| `FilterModal.tsx` | `lib/widgets/filter_modal.dart` |
| `AddMovieModal.tsx` | `lib/widgets/add_movie_modal.dart` |
| `MovieDetailModal.tsx` | `lib/widgets/movie_detail_modal.dart` |
| `OurStoriesView.tsx` | `lib/widgets/our_stories_view.dart` |
| `CoupleProfileView.tsx` | `lib/widgets/couple_profile_view.dart` |
| Grid "Início"/"Filas" (dentro do `App.tsx`) | `lib/widgets/catalog_view.dart` |

Toda a lógica de negócio foi preservada: fila / assistido / desistimos,
avaliação por corações, chat de memórias do casal (ela/eu), busca, filtro por
letra inicial, filtro por status, ordenação, edição de perfil do casal,
restaurar catálogo padrão, logout, e persistência local dos dados (equivalente
ao `localStorage` do app original, aqui via `shared_preferences`).

## Como rodar

Pré-requisitos: [Flutter SDK](https://docs.flutter.dev/get-started/install)
instalado e um dispositivo/emulador Android configurado.

```bash
cd cineduo_flutter
flutter pub get
flutter run
```

> O scaffold do Android (`android/`) já está incluído neste projeto. Na
> primeira execução, o Flutter cria automaticamente o arquivo
> `android/local.properties` apontando para o SDK do Flutter instalado na sua
> máquina — não é preciso criá-lo manualmente.

Se preferir gerar a pasta `ios/` (não incluída, pois o foco pedido é Android),
rode `flutter create --platforms=ios .` na raiz do projeto.

### Gerar um APK

```bash
flutter build apk --release
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`.

## Estrutura do projeto

```
lib/
  main.dart                 # entrada do app, roteamento login/app
  models/                   # Movie, CoupleProfile, enums
  data/                     # dados iniciais (filmes, sugestões, perfil demo)
  state/                    # AppState (ChangeNotifier + persistência)
  theme/                    # cores (noir/blush) e tipografia
  screens/                  # LoginScreen, HomeShell
  widgets/                  # todos os componentes de UI
```

## Decisões de portabilidade

- **Gerenciamento de estado:** `provider` + `ChangeNotifier`, o equivalente
  mais direto aos `useState`/`useEffect` do `App.tsx`.
- **Persistência:** `shared_preferences` (chave-valor local no dispositivo),
  substituindo o `localStorage` do navegador. Os dados dos filmes e do perfil
  são serializados em JSON, igual ao original.
- **Modais:** todos os `motion`/`AnimatePresence` do React foram substituídos
  por `showModalBottomSheet` nativo do Flutter (com arraste, handle e
  animação de entrada padrão do Android).
- **Tipografia:** `google_fonts` (Plus Jakarta Sans para títulos, Inter para
  texto), igual ao CSS original. As fontes são baixadas na primeira execução
  e cacheadas localmente pelo pacote.
- **Ícones do app:** placeholders simples (coração vermelho sobre fundo
  escuro) gerados automaticamente — vale substituir por uma arte final antes
  de publicar.

## Possíveis próximos passos

Como combinamos, esta primeira entrega foca em portar fielmente a aplicação
existente. Pontos que valem discutir na próxima rodada de melhorias:

- Ajustes de responsividade fina para tablets (grid já é adaptativo, mas dá
  para revisar espaçamentos/tamanhos de fonte em telas grandes)
- Suporte a tema claro/escuro seguindo o tema do sistema Android
  (hoje o app usa sempre o tema escuro "CineDuo", com um alternador
  noir/blush próprio)
- Persistência em nuvem (hoje os dados ficam só no aparelho)
- Autenticação real (a tela de login atual é decorativa, como no protótipo
  original)
- Upload de foto local em vez de só link direto de imagem
- Testes automatizados (unitários para `AppState` e de widget para as telas
  principais)
