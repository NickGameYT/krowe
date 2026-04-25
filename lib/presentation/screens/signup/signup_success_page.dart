import 'package:flutter/material.dart';

import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../app/main_shell.dart';

class SignupSuccessPage extends StatelessWidget {
  const SignupSuccessPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KroweTheme.kroweBgDark,
      body: SafeArea(
        child: SizedBox.expand(
          child: KroweAuthFrame(
            backgroundColor: KroweTheme.kroweBgWelcome,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 120),
                  Container(
                    width: 164,
                    height: 168,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF6C6B76), Color(0xFF3A393F)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.person_outline,
                        color: Color(0xFF262525), size: 74),
                  ),
                  const SizedBox(height: 36),
                  Text(
                    'Ваш аккаунт успешно создан!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: KroweTheme.krowePrimaryText,
                      fontFamily: KroweTheme.fontGotham,
                      fontWeight: FontWeight.w700,
                      fontSize: 28,
                      height: 1.2,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const MainShell(),
                        ),
                        (route) => false,
                      );
                    },
                    child: Text(
                      'Войти',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: KroweTheme.krowePrimaryText,
                        fontFamily: KroweTheme.fontGotham,
                        fontWeight: FontWeight.w700,
                        fontSize: 28,
                        decoration: TextDecoration.underline,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
