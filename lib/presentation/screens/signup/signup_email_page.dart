import 'package:flutter/material.dart';

import '../../../utils/krowe_validators.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../../widgets/krowe_primary_button.dart';
import '../../widgets/krowe_text_field.dart';
import 'signup_phone_page.dart';

class SignupEmailPage extends StatefulWidget {
  const SignupEmailPage({super.key});

  @override
  State<SignupEmailPage> createState() => _SignupEmailPageState();
}

class _SignupEmailPageState extends State<SignupEmailPage> {
  final _emailController = TextEditingController();
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onChanged);
  }

  void _onChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _emailController.removeListener(_onChanged);
    _emailController.dispose();
    super.dispose();
  }

  bool get _isValidEmail => isValidEmail(_emailController.text);

  @override
  Widget build(BuildContext context) {
    final email = _emailController.text.trim();
    final autoErrorVisible = email.isNotEmpty && !_isValidEmail;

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
                    'Добавьте email 1 / 4',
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
                    controller: _emailController,
                    label: 'Email',
                    hintText: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    textColor: const Color(0xFF111827),
                    hintColor: const Color(0x99000000),
                    fillColor: const Color(0xE6FFFFFF),
                    labelColor: const Color(0xFF111827),
                  ),
                  const SizedBox(height: 12),
                  AnimatedOpacity(
                    opacity: (_emailError != null || autoErrorVisible) ? 1 : 0,
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      _emailError ??
                          (autoErrorVisible
                              ? 'Введите корректный email (домен и зона, например .com)'
                              : ' '),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedScale(
                    duration: const Duration(milliseconds: 140),
                    scale: (_emailError != null || autoErrorVisible) ? 0.98 : 1,
                    child: KrowePrimaryButton(
                      text: 'Далее',
                      onPressed: () {
                        final email = _emailController.text.trim();
                        if (!isValidEmail(email)) {
                          setState(() {
                            _emailError =
                                'Введите корректный email (домен и зона, например .com)';
                          });
                          return;
                        }
                        setState(() => _emailError = null);
                        Navigator.of(context).push(
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) =>
                                SignupPhonePage(email: email),
                            transitionsBuilder: (_, anim, __, child) =>
                                FadeTransition(opacity: anim, child: child),
                          ),
                        );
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
