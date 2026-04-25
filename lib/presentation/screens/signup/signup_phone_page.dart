import 'package:flutter/material.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../../utils/krowe_validators.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_auth_frame.dart';
import '../../widgets/krowe_primary_button.dart';
import '../../widgets/krowe_text_field.dart';
import 'signup_code_page.dart';

class SignupPhonePage extends StatefulWidget {
  final String email;

  const SignupPhonePage({
    super.key,
    required this.email,
  });

  @override
  State<SignupPhonePage> createState() => _SignupPhonePageState();
}

class _SignupPhonePageState extends State<SignupPhonePage> {
  final _phoneController = TextEditingController();
  late final MaskTextInputFormatter _phoneMask;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phoneMask = MaskTextInputFormatter(
      mask: '+7 (###) ###-##-##',
      filter: {'#': RegExp(r'[0-9]')},
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  bool get _isValidPhone => isValidRuPhoneDigits(_phoneController.text);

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
                    'Добавьте телефон 2 / 4',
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
                    controller: _phoneController,
                    label: 'Номер телефона',
                    hintText: '+7 (999) 000-00-00',
                    keyboardType: TextInputType.phone,
                    textColor: const Color(0xFF111827),
                    hintColor: const Color(0x99000000),
                    fillColor: const Color(0xE6FFFFFF),
                    labelColor: const Color(0xFF111827),
                    inputFormatters: [_phoneMask],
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
                  const SizedBox(height: 10),
                  KrowePrimaryButton(
                    text: 'Запросить код',
                    onPressed: () {
                      if (!_isValidPhone) {
                        setState(
                          () => _error =
                              'Введите полный номер в формате +7 (___) ___-__-__',
                        );
                        return;
                      }
                      setState(() => _error = null);
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => SignupCodePage(
                            email: widget.email,
                            phone: _phoneController.text.trim(),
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
