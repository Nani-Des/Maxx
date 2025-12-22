//This validates the manager full name
class Validators{
static String? validateName(String? value) {
  if (value == null || value.isEmpty) {
    return 'Please enter your full name';
  }
  return null;
}

// This is to validate manager email
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

//This is to validate manager password
  static String? validatePassword(String? value) {
    if (value == null || value.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    return null;
  }

//This is to validate manager phone number
static String? validatePhoneNumber(String? value) {
  if (value == null || value.isEmpty) {
    return 'Please enter your phone number';
  }
  // Simple regex for phone numbers: allows digits, spaces, dashes, parentheses, and plus sign
  final phoneRegex = RegExp(r'^\+?[\d\s\-()]{7,15}$');
  if (!phoneRegex.hasMatch(value)) {
    return 'Please enter a valid phone number';
  }
  return null;
}

//This is to validate manager confirm password
 static String? validateConfirmPassword(String? confirmPassword, String? originalPassword) {
   if (confirmPassword != originalPassword) {
     return 'Passwords do not match';
  }
   return null;
 }

  /// Validates manager code (cannot be empty)
  static String? validateManagerCode(String? value) {
    if (value == null || value.isEmpty) {
      return "Please enter the manager's code";
    }
    if (value.length < 6) {
      return "Manager's code must be at least 6 characters";
    }
    return null;
  }
}
