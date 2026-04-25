import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../../widgets/krowe_primary_button.dart';
import '../../widgets/krowe_text_field.dart';
import 'signup_password_page.dart';

class SignupCodePage extends StatefulWidget {
  final String email;
  final String phone;

  const SignupCodePage({
    super.key,
    required this.email,
    required this.phone,
  });

  @override
  State<SignupCodePage> createState() => _SignupCodePageState();
}

class _SignupCodePageState extends State<SignupCodePage> {
  final _codeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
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
                    'Верификация номера 3 / 4',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: KroweTheme.fontGotham,
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Отправлен 5-значный код\nна номер ${widget.phone}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  KroweTextField(
                    controller: _codeController,
                    label: 'Код из SMS',
                    hintText: '0 0 0 0 0',
                    keyboardType: TextInputType.number,
                    textColor: const Color(0xFF111827),
                    hintColor: const Color(0x99000000),
                    fillColor: const Color(0xE6FFFFFF),
                    labelColor: const Color(0xFF111827),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Демо-код: 11111',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedOpacity(
                    opacity: _error == null ? 0 : 1,
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      _error ?? ' ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  KrowePrimaryButton(
                    text: 'Подтвердить номер',
                    onPressed: () {
                      final code = _codeController.text.trim();
                      if (code.length != 5 || code != '11111') {
                        setState(() => _error = 'Неверный код подтверждения');
                        return;
                      }
                      setState(() => _error = null);
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => SignupPasswordPage(
                            email: widget.email,
                            phone: widget.phone,
                          ),
                          transitionsBuilder: (_, anim, __, child) =>
                              FadeTransition(opacity: anim, child: child),
                        ),
                      );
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
}
