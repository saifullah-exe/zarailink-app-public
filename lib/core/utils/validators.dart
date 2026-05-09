/// Input validators for forms
class Validators {
  static String? email(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) return 'Enter a valid email';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.isEmpty) return 'Phone number is required';
    final phoneRegex = RegExp(r'^03\d{9}$');
    if (!phoneRegex.hasMatch(value))
      return 'Enter a valid Pakistani phone number';
    return null;
  }

  static String? required(String? value) {
    if (value == null || value.isEmpty) return 'This field is required';
    return null;
  }
}
