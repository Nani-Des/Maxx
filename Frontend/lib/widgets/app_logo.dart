// lib/widgets/app_logo.dart
import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    // Prefer an image asset for the logo. Place your logo at
    // `assets/images/app_logo.png` and register it in pubspec.yaml.
    // If the asset isn't available, fall back to the water_drop icon.
    return Image.asset(
      'assets/images/app_logo.jpeg',
      width: size,
      height: size,
      errorBuilder:
          (_, _, _) => Icon(
            Icons.water_drop,
            size: size,
            color: const Color(0xFF0066CC),
          ),
    );
  }
}
