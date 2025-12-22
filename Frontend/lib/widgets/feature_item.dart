import 'package:flutter/material.dart';

class FeatureItem extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color? iconColor;
  final Color? iconBackgroundColor;
  final double? iconSize;
  final double? width;

  const FeatureItem({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.iconColor,
    this.iconBackgroundColor,
    this.iconSize,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? 200, // Default width of 200 if not specified
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon with circular background
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:
                  iconBackgroundColor ??
                  const Color(0xFF0066CC).withAlpha((0.1 * 255).toInt()),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: iconSize ?? 30,
              color: iconColor ?? const Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 16),

          // Feature title
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),

          // Feature description
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
