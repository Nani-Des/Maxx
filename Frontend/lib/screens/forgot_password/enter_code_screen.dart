import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/utils/navigation_helper.dart';

/// SCREEN 2: ENTER 6-DIGIT CODE
class EnterCodeScreen extends StatefulWidget {
  final String email; // Email passed from previous screen
  const EnterCodeScreen({super.key, required this.email});

  @override
  State<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends State<EnterCodeScreen> {
  final _codeController = TextEditingController(); // Controller for code input
  bool _isSubmitting = false; // Tracks if submit is in progress
  bool _canResend = false; // Tracks if "Resend" is enabled
  int _secondsLeft = 60; // Countdown seconds
  Timer? _timer; // Timer for countdown
  final Color _primaryColor = const Color(0xFF0066CC);

  @override
  void initState() {
    super.initState(); // Call base init
    _startCountdown(); // Begin the 60s resend countdown
  }

  @override
  void dispose() {
    _timer?.cancel(); // Cancel countdown timer
    _codeController.dispose(); // Dispose text controller
    super.dispose(); // Call base dispose
  }

  /// Start a 60s timer disabling “Resend”
  void _startCountdown() {
    setState(() {
      _canResend = false; // Disable the Resend button
      _secondsLeft = 60; // Reset countdown
    });
    _timer?.cancel(); // Cancel any existing timer
    // Create a periodic timer that ticks every second
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        // When countdown finishes
        timer.cancel(); // Stop the timer
        setState(() => _canResend = true); // Enable Resend button
      } else {
        setState(() => _secondsLeft--); // Decrement the countdown
      }
    });
  }

  /// Cancel timer and navigate back to change email
  void _changeEmail() {
    _timer?.cancel();
    NavigationHelper.goToForgotPasswordEmail(context);
  }

  /// Called when user taps "Resend"
  Future<void> _resendCode() async {
    if (!_canResend) return; // If not allowed, do nothing

    try {
      final response = await AuthService.enterEmail(email: widget.email);

      if (!mounted) return;

      final responseBody = jsonDecode(response.body);
      final message = responseBody['message'] ?? 'Unknown error occurred';

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $message'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Couldn't resend code: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }

    _startCountdown(); // Restart the countdown
  }

  /// Called when user taps "Submit"
  Future<void> _submitCode() async {
    // Require exactly 6 digits
    if (_codeController.text.length != 6) return;
    setState(() => _isSubmitting = true); // Show loading state

    try {
      final response = await AuthService.verifyOtp(
        email: widget.email,
        otp: _codeController.text,
      );

      if (!mounted) return; // Ensure widget still in tree

      final responseBody = jsonDecode(response.body);
      final message = responseBody['message'] ?? 'Invalid email or OTP.';

      if (response.statusCode == 200) {
        // OTP verified successfully
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.green),
        );

        // Extract user type from response
        final userType =
            responseBody['userType'] ??
            'customer'; // Default to customer if not provided

        // Navigate to NewPasswordScreen on success with email, OTP, and user type
        NavigationHelper.goToForgotPasswordNew(
          context,
          widget.email,
          _codeController.text,
          userType,
        );
      } else {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $message'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Invalid email or OTP. ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSubmitting = false); // Hide loading state
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Avoid system status bar/notches
        child: SingleChildScrollView(
          // Make content scrollable
          padding: const EdgeInsets.all(24), // Uniform padding
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- HEADER: Logo + App Name ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 32,
                    color: _primaryColor,
                  ), // Droplet icon
                  const SizedBox(width: 8), // Spacing
                  Text(
                    'MAXX Natural Mineral Water', // App title
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48), // Vertical spacing
              // --- INSTRUCTION (centered) ---
              const Text(
                'Input the 6-digit code sent to your email',
                textAlign: TextAlign.center, // Center text horizontally
                style: TextStyle(
                  fontSize: 16,
                  color: Color.fromARGB(255, 167, 164, 164),
                ),
              ),
              const SizedBox(height: 16), // Spacing
              // --- Code Input (fixed width) ---
              Center(
                child: SizedBox(
                  width: 200, // Fixed width
                  child: TextField(
                    controller: _codeController, // Binds to controller
                    maxLength: 6, // Limit to 6 chars
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 16,
                      ),
                      labelText: '6-digit code', // Field label
                      counterText: '', // Hide counter
                      prefixIcon: const Icon(Icons.vpn_key),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24), // Spacing
              // --- Submit Button (same width, white text) ---
              Center(
                child: SizedBox(
                  width: 200, // Match field width
                  height: 48, // Fixed height
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor, // Button color
                      foregroundColor: Colors.white, // Text color
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isSubmitting
                            // Show spinner when submitting
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            // Normal state
                            : const Text(
                              'Submit',
                              style: TextStyle(fontSize: 16),
                            ),
                  ),
                ),
              ),
              const SizedBox(height: 16), // Spacing
              // --- Resend Row ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Didn't receive the code? ",
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  TextButton(
                    onPressed: _canResend ? _resendCode : null,
                    child: Text(
                      _canResend ? 'Resend' : 'Resend in ${_secondsLeft}s',
                      style: TextStyle(
                        color: _canResend ? _primaryColor : Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
              // Change Email link
              Center(
                child: TextButton(
                  onPressed: _changeEmail,
                  child: const Text('Change Email'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
