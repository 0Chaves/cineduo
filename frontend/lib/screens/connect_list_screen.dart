import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/lista.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Só aceita o alfabeto que o backend usa pros códigos de convite (sem
/// 0/O/1/I/L, pra evitar ambiguidade) e força maiúsculas, pra quem for digitar
/// não conseguir nem tentar um caractere que o servidor nunca aceitaria.
class _CodigoConviteFormatter extends TextInputFormatter {
  static const _alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final texto = newValue.text.toUpperCase().split('').where(_alfabeto.contains).join();
    return TextEditingValue(text: texto, selection: TextSelection.collapsed(offset: texto.length));
  }
}

/// Tela exibida sempre que o usuário está logado mas ainda não participa de
/// uma lista: criar uma nova (e mostrar o código pro parceiro) ou entrar
/// numa existente com um código recebido.
class ConnectListScreen extends StatefulWidget {
  const ConnectListScreen({super.key});

  @override
  State<ConnectListScreen> createState() => _ConnectListScreenState();
}

class _ConnectListScreenState extends State<ConnectListScreen> {
  bool _modoEntrar = false;
  final _nomeController = TextEditingController(text: 'Nossa Lista');
  final _codigoController = TextEditingController();
  String? _erroLocal;

  @override
  void dispose() {
    _nomeController.dispose();
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _criar() async {
    if (_nomeController.text.trim().isEmpty) {
      setState(() => _erroLocal = 'Dê um nome pra sua lista.');
      return;
    }
    setState(() => _erroLocal = null);
    final app = context.read<AppState>();
    final ok = await app.criarLista(_nomeController.text.trim());
    if (!mounted || ok) return;
    setState(() => _erroLocal = app.erro ?? 'Não foi possível criar a lista.');
  }

  Future<void> _entrar() async {
    if (_codigoController.text.length != 8) {
      setState(() => _erroLocal = 'O código tem 8 caracteres.');
      return;
    }
    setState(() => _erroLocal = null);
    final app = context.read<AppState>();
    final ok = await app.entrarNaLista(_codigoController.text);
    if (!mounted || ok) return;
    setState(() => _erroLocal = app.erro ?? 'Não foi possível entrar na lista.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.noir;
    final app = context.watch<AppState>();

    if (app.minhaLista != null && app.aguardandoConfirmacaoConvite) {
      return _buildCodigoCriado(context, colors, app.minhaLista!);
    }

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent.withOpacity(0.15),
                  ),
                  child: Icon(Icons.people_alt_rounded, color: colors.accent, size: 26),
                ),
                const SizedBox(height: 16),
                Text(
                  'Conecte-se à sua dupla',
                  textAlign: TextAlign.center,
                  style: AppText.display(color: colors.textPrimary, fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Crie uma lista e compartilhe o código, ou entre numa lista que já existe.',
                  textAlign: TextAlign.center,
                  style: AppText.body(color: colors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: colors.surfaceAlt, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Expanded(child: _modoButton('Criar lista', !_modoEntrar, () => setState(() { _modoEntrar = false; _erroLocal = null; }), colors)),
                      Expanded(child: _modoButton('Entrar com código', _modoEntrar, () => setState(() { _modoEntrar = true; _erroLocal = null; }), colors)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: _modoEntrar ? _buildEntrarForm(colors, app.isLoading) : _buildCriarForm(colors, app.isLoading),
                ),
                if (_erroLocal != null) ...[
                  const SizedBox(height: 14),
                  Text(_erroLocal!, textAlign: TextAlign.center, style: AppText.body(color: colors.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modoButton(String label, bool isActive, VoidCallback onTap, AppColors colors) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppText.body(color: isActive ? Colors.white : colors.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildCriarForm(AppColors colors, bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Nome da lista', style: AppText.body(color: colors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        _textField(_nomeController, colors, 'Ex: Cinema do Casal'),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: isLoading ? null : _criar,
            style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(
              isLoading ? 'CRIANDO...' : 'CRIAR LISTA',
              style: AppText.body(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEntrarForm(AppColors colors, bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Código de convite', style: AppText.body(color: colors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(color: colors.background, border: Border.all(color: colors.borderStrong), borderRadius: BorderRadius.circular(10)),
          child: TextField(
            controller: _codigoController,
            textAlign: TextAlign.center,
            maxLength: 8,
            inputFormatters: [_CodigoConviteFormatter()],
            style: AppText.display(color: colors.accent, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 6),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'XXXXXXXX',
              hintStyle: AppText.display(color: colors.textMuted, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 6),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: isLoading ? null : _entrar,
            style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(
              isLoading ? 'ENTRANDO...' : 'ENTRAR NA LISTA',
              style: AppText.body(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _textField(TextEditingController controller, AppColors colors, String hint) {
    return Container(
      decoration: BoxDecoration(color: colors.background, border: Border.all(color: colors.borderStrong), borderRadius: BorderRadius.circular(10)),
      child: TextField(
        controller: controller,
        style: AppText.body(color: colors.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppText.body(color: colors.textMuted, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildCodigoCriado(BuildContext context, AppColors colors, Lista lista) {
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent.withOpacity(0.15)),
                    child: Icon(Icons.celebration_rounded, color: colors.accent, size: 30),
                  ),
                  const SizedBox(height: 16),
                  Text('"${lista.nome}" foi criada!',
                      textAlign: TextAlign.center,
                      style: AppText.display(color: colors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('Compartilhe este código com seu par para que ele(a) entre na lista:',
                      textAlign: TextAlign.center,
                      style: AppText.body(color: colors.textSecondary, fontSize: 12.5)),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: Border.all(color: colors.accent.withOpacity(0.4)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Text(
                          lista.codigoConvite,
                          style: AppText.display(color: colors.accent, fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 8),
                        ),
                        const SizedBox(height: 14),
                        TextButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: lista.codigoConvite));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Código copiado!')),
                            );
                          },
                          icon: Icon(Icons.copy_rounded, size: 16, color: colors.accentSoft),
                          label: Text('Copiar código', style: AppText.body(color: colors.accentSoft, fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => context.read<AppState>().confirmarConvite(),
                      style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('CONTINUAR', style: AppText.body(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
