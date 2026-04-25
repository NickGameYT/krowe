/// Валидация email: не только «есть @», но и домен с TLD ≥ 2 символов.
bool isValidEmail(String raw) {
  final email = raw.trim();
  if (email.isEmpty || email.contains(' ') || email.contains('..')) {
    return false;
  }
  final at = email.indexOf('@');
  if (at <= 0 || at != email.lastIndexOf('@')) return false;

  final local = email.substring(0, at);
  final domain = email.substring(at + 1);
  if (local.isEmpty || domain.isEmpty) return false;
  if (local.startsWith('.') || local.endsWith('.')) return false;
  if (domain.startsWith('.') || domain.endsWith('.')) return false;
  if (!domain.contains('.')) return false;

  // TLD минимум 2 латинские буквы (поддержка .museum и т.п.)
  final tld = domain.split('.').last;
  if (tld.length < 2) return false;
  if (!RegExp(r'^[a-zA-Z]+$').hasMatch(tld)) return false;

  // Практичный regex для типичных email (RFC-подобный, без экзотики)
  final re = RegExp(
    r"^[a-zA-Z0-9](?:[a-zA-Z0-9._%+\-]{0,62}[a-zA-Z0-9])?"
    r"@"
    r"[a-zA-Z0-9](?:[a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?"
    r"(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?)+$",
  );
  return re.hasMatch(email);
}

/// Цифры телефона после нормализации (РФ: 10 цифр без ведущей 7).
String phoneDigitsNormalized(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.length == 11 && d.startsWith('7')) {
    d = d.substring(1);
  }
  if (d.length == 11 && d.startsWith('8')) {
    d = d.substring(1);
  }
  return d;
}

bool isValidRuPhoneDigits(String raw) => phoneDigitsNormalized(raw).length == 10;
