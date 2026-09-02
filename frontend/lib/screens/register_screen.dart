import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState?.validate() != true) return;
    final app = context.read<AppState>();
    final ok = await app.registrar(
      nome: _nomeController.text.trim(),
      email: _emailController.text.trim(),
      password: _senhaController.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(app.erro ?? 'Não foi possível criar a conta.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.noir;
    final isLoading = context.watch<AppState>().isLoading;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: colors.textPrimary),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                Text(
                  'Criar conta',
                  style: AppText.display(color: colors.accent, fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'É rápido — só precisa disso pra começar',
                  textAlign: TextAlign.center,
                  style: AppText.body(color: colors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label('Nome', colors),
                        const SizedBox(height: 6),
                        _field(
                          controller: _nomeController,
                          colors: colors,
                          hint: 'Como podemos te chamar?',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null,
                        ),
                        const SizedBox(height: 16),
                        _label('E-mail', colors),
                        const SizedBox(height: 6),
                        _field(
                          controller: _emailController,
                          colors: colors,
                          hint: 'nome@exemplo.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Campo obrigatório';
                            if (!v.contains('@')) return 'E-mail inválido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _label('Senha', colors),
                        const SizedBox(height: 6),
                        _field(
                          controller: _senhaController,
                          colors: colors,
                          hint: 'Mínimo de 8 caracteres',
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: colors.textMuted,
                              size: 18,
                            ),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Campo obrigatório';
                            if (v.length < 8) return 'Mínimo de 8 caracteres';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _label('Confirmar senha', colors),
                        const SizedBox(height: 6),
                        _field(
                          controller: _confirmarSenhaController,
                          colors: colors,
                          hint: 'Repita a senha',
                          obscureText: _obscurePassword,
                          validator: (v) => (v != _senhaController.text) ? 'As senhas não coincidem' : null,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _handleSubmit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: Text(
                              isLoading ? 'CRIANDO CONTA...' : 'CRIAR CONTA',
                              style: AppText.body(color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: 1.2, fontSize: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text, AppColors colors) {
    return Text(text, style: AppText.body(color: colors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600));
  }

  Widget _field({
    required TextEditingController controller,
    required AppColors colors,
    required String hint,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: AppText.body(color: colors.textPrimary, fontSize: 14),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppText.body(color: colors.textMuted, fontSize: 14),
        filled: true,
        fillColor: colors.background,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: colors.borderStrong)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: colors.borderStrong)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: colors.accent)),
      ),
    );
  }
}
