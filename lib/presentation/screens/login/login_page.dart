import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../utils/krowe_validators.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../../widgets/krowe_primary_button.dart';
import '../../widgets/krowe_text_field.dart';
import '../app/main_shell.dart';
import 'reset_password_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorText;

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KroweTheme.kroweBgDark,
      body: SafeArea(
        child: SizedBox.expand(
          child: KroweAuthFrame(
            backgroundColor: KroweTheme.kroweBgAuth,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 90, 24, 24),
              child: Column(
                children: [
                  Text(
                    'Войти в аккаунт',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: KroweTheme.fontGotham,
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 24),
                  KroweTextField(
                    controller: _loginController,
                    label: 'Email',
                    hintText: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    textColor: const Color(0xFF111827),
                    hintColor: const Color(0x99000000),
                    fillColor: const Color(0xE6FFFFFF),
                    labelColor: const Color(0xFF111827),
                  ),
                  const SizedBox(height: 10),
                  KroweTextField(
                    controller: _passwordController,
                    label: 'Пароль',
                    hintText: 'Введите пароль',
                    obscureText: true,
                    textColor: const Color(0xFF111827),
                    hintColor: const Color(0x99000000),
                    fillColor: const Color(0xE6FFFFFF),
                    labelColor: const Color(0xFF111827),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) => const ResetPasswordPage(),
                            transitionsBuilder: (_, anim, __, child) =>
                                FadeTransition(opacity: anim, child: child),
                          ),
                        );
                      },
                      child: const Text(
                        'Забыли пароль?',
                        style: TextStyle(
                          color: Colors.white,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: _errorText == null ? 0 : 1,
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      _errorText ?? ' ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedScale(
                    duration: const Duration(milliseconds: 140),
                    scale: _isLoading ? 0.98 : 1,
                    child: KrowePrimaryButton(
                      text: 'Войти в аккаунт',
                      enabled: !_isLoading,
                      onPressed: _isLoading
                          ? null
                          : () async {
                              final email = _loginController.text.trim();
                              final password = _passwordController.text.trim();

                              if (!isValidEmail(email) || password.isEmpty) {
                                setState(() => _errorText =
                                    'Введите корректный email и пароль');
                                return;
                              }

                              setState(() {
                                _isLoading = true;
                                _errorText = null;
                              });

                              try {
                                await FirebaseAuth.instance
                                    .signInWithEmailAndPassword(
                                  email: email,
                                  password: password,
                                );

                                if (!mounted) return;
                                // ignore: use_build_context_synchronously
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) => const MainShell(),
                                  ),
                                  (route) => false,
                                );
                              } on FirebaseAuthException catch (e) {
                                if (!mounted) return;
                                setState(() {
                                  _errorText = e.message ?? 'Ошибка входа';
                                });
                              } finally {
                                if (mounted) {
                                  setState(() => _isLoading = false);
                                }
                              }
                            },
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
