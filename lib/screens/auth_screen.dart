import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty ||
        password.length < 8 ||
        (_creatingAccount && _name.text.trim().isEmpty)) {
      _message(_creatingAccount
          ? 'Informe nome, e-mail e senha com pelo menos 8 caracteres.'
          : 'Informe e-mail e senha com pelo menos 8 caracteres.');
      return;
    }
    setState(() => _busy = true);
    try {
      final auth = Supabase.instance.client.auth;
      if (_creatingAccount) {
        final result = await auth.signUp(
            email: email,
            password: password,
            data: {'display_name': _name.text.trim()},
            emailRedirectTo: 'com.svfinancas.app://login-callback/');
        if (result.session == null && mounted) {
          _message('Conta criada. Confirme seu e-mail para entrar.');
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (error) {
      if (mounted) _message(_friendlyError(error.message));
    } catch (_) {
      if (mounted) _message('Não foi possível conectar. Verifique a internet.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      _message('Informe seu e-mail para receber o link de recuperação.');
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'com.svfinancas.app://login-callback/',
      );
      if (mounted) {
        _message(
            'Se o e-mail estiver cadastrado, enviaremos um link de recuperação.');
      }
    } on AuthException catch (error) {
      if (mounted) _message(_friendlyError(error.message));
    } catch (_) {
      if (mounted)
        _message('Não foi possível enviar o link. Verifique a conexão.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(String value) {
    final message = value.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'E-mail ou senha não conferem.';
    }
    if (message.contains('already registered')) {
      return 'Este e-mail já possui uma conta. Entre em vez de criar outra.';
    }
    if (message.contains('email not confirmed')) {
      return 'Confirme seu e-mail antes de entrar.';
    }
    return value;
  }

  void _message(String value) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.navy,
                      child: Text('SV',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 22),
                    Text(
                        _creatingAccount
                            ? 'Crie sua conta'
                            : 'Entre na sua conta',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    const Text(
                        'Acesse suas informações financeiras em seus dispositivos.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 26),
                    if (_creatingAccount) ...[
                      TextField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                              labelText: 'Nome',
                              prefixIcon: Icon(Icons.person_outline))),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: const InputDecoration(
                            labelText: 'E-mail',
                            prefixIcon: Icon(Icons.email_outlined))),
                    const SizedBox(height: 12),
                    TextField(
                        controller: _password,
                        obscureText: _hidePassword,
                        decoration: InputDecoration(
                            labelText: 'Senha (mínimo 8 caracteres)',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                                onPressed: () => setState(
                                    () => _hidePassword = !_hidePassword),
                                icon: Icon(_hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined)))),
                    const SizedBox(height: 20),
                    FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Text(
                                _creatingAccount ? 'Criar conta' : 'Entrar')),
                    if (!_creatingAccount)
                      TextButton(
                          onPressed: _busy ? null : _resetPassword,
                          child: const Text('Esqueci minha senha')),
                    TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(
                                () => _creatingAccount = !_creatingAccount),
                        child: Text(_creatingAccount
                            ? 'Já tenho conta · Entrar'
                            : 'Criar uma conta')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
