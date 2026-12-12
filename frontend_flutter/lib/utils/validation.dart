class ValidationResult {
  final bool isValid;
  final String? error;
  const ValidationResult(this.isValid, [this.error]);
}

class Validators {
  static ValidationResult validateName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return const ValidationResult(false, 'Full name is required.');
    }
    if (trimmed.length < 2) {
      return const ValidationResult(false, 'Name must be at least 2 characters.');
    }
    return const ValidationResult(true);
  }

  static ValidationResult validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return const ValidationResult(false, 'Email address is required.');
    }
    final regex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!regex.hasMatch(trimmed)) {
      return const ValidationResult(false, 'Please enter a valid email address.');
    }
    return const ValidationResult(true);
  }

  static ValidationResult validatePassword(String value) {
    if (value.isEmpty) {
      return const ValidationResult(false, 'Password is required.');
    }
    if (value.length < 8) {
      return const ValidationResult(false, 'Password must be at least 8 characters.');
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return const ValidationResult(false, 'Include at least 1 uppercase letter.');
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return const ValidationResult(false, 'Include at least 1 number.');
    }
    return const ValidationResult(true);
  }

  static ValidationResult validateConfirmPassword(String password, String confirm) {
    if (confirm.isEmpty) {
      return const ValidationResult(false, 'Please confirm your password.');
    }
    if (password != confirm) {
      return const ValidationResult(false, 'Passwords do not match.');
    }
    return const ValidationResult(true);
  }
}
