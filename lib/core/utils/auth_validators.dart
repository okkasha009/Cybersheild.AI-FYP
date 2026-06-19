class AuthValidators {
  AuthValidators._();

  static final RegExp _uppercaseRegex = RegExp(r'[A-Z]');
  static final RegExp _numberRegex = RegExp(r'\d');
  static final RegExp _specialCharRegex = RegExp(
    r'[!@#$%^&*(),.?":{}|<>_\-\[\]\\/~`+=;]',
  );

  static final RegExp _pakistaniPhoneRegex = RegExp(r'^(?:\+92|92|0)3\d{9}$');

  static String? validateStrongPassword(String? value) {
    final password = (value ?? '').trim();
    if (password.isEmpty) {
      return 'Please enter a password';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (!_uppercaseRegex.hasMatch(password)) {
      return 'Password must include at least one uppercase letter';
    }
    if (!_numberRegex.hasMatch(password)) {
      return 'Password must include at least one number';
    }
    if (!_specialCharRegex.hasMatch(password)) {
      return 'Password must include at least one special character';
    }
    return null;
  }

  static bool isStrongPassword(String value) {
    return validateStrongPassword(value) == null;
  }

  static String? validatePakistaniPhone(
    String? value, {
    bool isRequired = true,
  }) {
    final input = (value ?? '').trim();
    if (input.isEmpty) {
      return isRequired ? 'Phone number is required' : null;
    }

    if (!isValidPakistaniPhone(input)) {
      return 'Enter a valid Pakistani phone number';
    }

    return null;
  }

  static bool isValidPakistaniPhone(String value) {
    final compact = _compactPhone(value);
    return _pakistaniPhoneRegex.hasMatch(compact);
  }

  static String normalizePakistaniPhone(String value) {
    final compact = _compactPhone(value);
    if (compact.startsWith('+92')) {
      return compact;
    }
    if (compact.startsWith('92')) {
      return '+$compact';
    }
    if (compact.startsWith('0')) {
      return '+92${compact.substring(1)}';
    }
    return compact;
  }

  static String _compactPhone(String value) {
    return value.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
  }
}