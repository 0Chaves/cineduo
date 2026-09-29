import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/connect_list_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_text.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const CineDuoApp());
}

class CineDuoApp extends StatelessWidget {
  const CineDuoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        title: 'CineDuo',
        debugShowCheckedModeBanner: false,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.noir.background,
          colorScheme: ColorScheme.dark(
            primary: AppColors.noir.accent,
            secondary: AppColors.noir.accentSoft,
            surface: AppColors.noir.surface,
          ),
          useMaterial3: true,
        ),
        home: const AuthGate(),
      ),
    );
  }
}

/// Decide qual tela mostrar de acordo com o estado da sessão: carregando,
/// deslogado, logado mas sem lista ainda, ou pronto (com lista). Reage
/// sozinho a mudanças de AppState — login/registro/criar-lista/entrar-na-lista
/// trocam de tela automaticamente assim que terminam.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    if (app.isBootstrapping) {
      return Scaffold(
        backgroundColor: AppColors.noir.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.noir.accent),
        ),
      );
    }

    if (app.usuarioAtual == null) {
      return const LoginScreen();
    }

    // Quem tem lista é decidido pela flag primeiroLogin (persistida no banco,
    // ver Usuario.primeiroLogin) - não pelo sucesso de GET /listas/minha ter
    // voltado a tempo. Antes disso, uma falha/demora passageira nesse fetch
    // fazia quem já tinha lista ver a tela de criação por um instante.
    if (app.usuarioAtual!.primeiroLogin || app.aguardandoConfirmacaoConvite) {
      return const ConnectListScreen();
    }

    if (app.minhaLista == null) {
      return const _CarregandoListaScreen();
    }

    return const HomeShell();
  }
}

/// Mostrada para quem já sabemos que tem lista (primeiroLogin == false) mas
/// cujos dados (GET /listas/minha) ainda não voltaram ou falharam - nunca cai
/// na tela de criar lista, já que sabemos que ela existe.
class _CarregandoListaScreen extends StatelessWidget {
  const _CarregandoListaScreen();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.noir.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.noir.accent),
            if (!app.carregandoMinhaLista) ...[
              const SizedBox(height: 24),
              Text(
                'Não foi possível carregar sua lista.',
                style: AppText.body(color: AppColors.noir.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.read<AppState>().carregarMinhaLista(),
                child: Text(
                  'Tentar novamente',
                  style: AppText.body(color: AppColors.noir.accent, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
