import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../../widgets/krowe_primary_button.dart';
import '../../widgets/krowe_text_field.dart';
import '../../widgets/password_strength_meter.dart';
import 'signup_success_page.dart';

class SignupPasswordPage extends StatefulWidget {
  final String email;
  final String? phone;

  const SignupPasswordPage({
    super.key,
    required this.email,
    this.phone,
  });

  @override
  State<SignupPasswordPage> createState() => _SignupPasswordPageState();
}

class _SignupPasswordPageState extends State<SignupPasswordPage> {
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onChanged);
  }

  void _onChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onChanged);
    _passwordController.dispose();
    super.dispose();
  }

  bool get _hasMin8 => _passwordController.text.length >= 8;

  bool get _hasSpecial {
    final v = _passwordController.text;
    return RegExp(r'[#_!$@]').hasMatch(v);
  }

  bool get _hasUpper => RegExp(r'[A-Z]').hasMatch(_passwordController.text);

  int get _score {
    int s = 0;
    if (_hasMin8) s++;
    if (_hasSpecial) s++;
    if (_hasUpper) s++;
    return s;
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
                    'Создайте пароль 4 / 4',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: KroweTheme.fontGotham,
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 20),
                  KroweTextField(
                    controller: _passwordController,
                    label: 'Пароль',
                    hintText: 'Введите пароль',
                    obscureText: true,
                    fillColor: const Color(0xE6FFFFFF),
                    textColor: const Color(0xFF111827),
                    hintColor: const Color(0x99000000),
                    labelColor: const Color(0xFF111827),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: PasswordStrengthMeter(score: _score),
                  ),
                  const SizedBox(height: 12),
                  _criterion('Не менее 8 символов', _hasMin8),
                  _criterion('Содержит специальные знаки', _hasSpecial),
                  _criterion('Заглавные буквы', _hasUpper),
                  const SizedBox(height: 8),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 140),
                    opacity: _errorText == null ? 0 : 1,
                    child: Text(
                      _errorText ?? ' ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : KrowePrimaryButton(
                          text: 'Продолжить',
                          enabled: _score == 3,
                          onPressed: () async {
                            if (_score != 3) return;
                            setState(() {
                              _isLoading = true;
                              _errorText = null;
                            });

                            final email = widget.email.trim();
                            final password = _passwordController.text.trim();

                            try {
                              await FirebaseAuth.instance
                                  .createUserWithEmailAndPassword(
                                email: email,
                                password: password,
                              );

                              if (!mounted) return;
                              // ignore: use_build_context_synchronously
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const SignupSuccessPage(),
                                ),
                                (route) => false,
                              );
                            } on FirebaseAuthException catch (e) {
                              if (!mounted) return;
                              setState(() {
                                _errorText = e.message ?? 'Ошибка регистрации';
                              });
                            } finally {
                              if (mounted) {
                                setState(() {
                                  _isLoading = false;
                                });
                              }
                            }
                          },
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

  Widget _criterion(String text, bool success) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            success ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: success ? KroweTheme.meterGreen : const Color(0xFF64748B),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
