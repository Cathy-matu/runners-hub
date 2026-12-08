/// Form validators. Each returns an error message, or null when valid.
class Validators {
  Validators._();

  static String? required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(text);
    return ok ? null : 'Enter a valid email address';
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 6) return 'Use at least 6 characters';
    return null;
  }

  /// Whole number within [min]..[max]. [message] overrides the range text.
  static String? intRange(String? value, int min, int max, {String? message}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Required';
    final number = int.tryParse(text);
    if (number == null) return 'Numbers only';
    if (number < min || number > max) return message ?? '$min–$max';
    return null;
  }

  /// Decimal number within [min]..[max].
  static String? decimal(
    String? value, {
    double min = 0,
    double max = 10000,
    String? message,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Required';
    final number = double.tryParse(text);
    if (number == null || !number.isFinite) return 'Numbers only';
    if (number < min || number > max) {
      return message ?? '${min.round()}–${max.round()}';
    }
    return null;
  }
}
