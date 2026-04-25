import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../utils/krowe_validators.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../../widgets/krowe_primary_button.dart';
import '../../widgets/krowe_text_field.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _emailController = TextEditingController();
  bool _sending = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    if (!isValidEmail(_emailController.text.trim())) {
      setState(() => _error = 'Введите корректный email (домен и зона)');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
      _success = null;
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );
      if (mounted) {
        setState(() => _success = 'Письмо для сброса пароля отправлено');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = e.message ?? 'Ошибка отправки');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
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
                    'Сброс пароля',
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
                    opacity: _error == null ? 0 : 1,
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      _error ?? ' ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: _success == null ? 0 : 1,
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      _success ?? ' ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF166534), fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  KrowePrimaryButton(
                    text: _sending ? 'Отправка...' : 'Отправить ссылку',
                    enabled: !_sending,
                    onPressed: _sendReset,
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
