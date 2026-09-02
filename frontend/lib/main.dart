import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/connect_list_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';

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

    if (app.minhaLista == null || app.aguardandoConfirmacaoConvite) {
      return const ConnectListScreen();
    }

    return const HomeShell();
  }
}
