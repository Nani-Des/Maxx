// Validators for customer input fields in the MAXX Natural Mineral Water application
// This applies to the frontend of the application,
// specifically for user registration and user sign in.

// Validator for all the required fields
String? requiredValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'This field is required';
  }
  return null;
}

// Validator for the email address
String? emailValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'This field is required';
  }
  final emailRegex = RegExp(r'^[\w.-]+@(gmail|yahoo)\.[\w-]{2,4}$');
  if (!emailRegex.hasMatch(value)) {
    return 'Please enter a valid email (gmail or yahoo)';
  }
  return null;
}

// Validator for the phone number
String? phoneValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'This field is required';
  }
  final phoneRegex = RegExp(r'^\+?\d{7,15}$');
  if (!phoneRegex.hasMatch(value)) {
    return 'Please enter a valid phone number';
  }
  return null;
}

// Validator for the password
String? passwordValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'This field is required';
  }
  if (value.length < 6) {
    return 'Password must be at least 6 characters';
  }
  return null;
}

// Validator for the confirm password field
String? confirmPasswordValidator(String? value, String originalPassword) {
  if (value == null || value.trim().isEmpty) {
    return 'This field is required';
  }
  if (value != originalPassword) {
    return 'Passwords do not match';
  }
  return null;
}
