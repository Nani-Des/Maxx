import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/router/routes.dart';

/// A small reusable back button that:
/// - Pops navigation when possible.
/// - If there's no back history, it will navigate to [fallbackRoute] if provided.
/// - Optionally hides itself when there's no back history and no fallback route.
class AppBackButton extends StatelessWidget {
  final double size;
  final Color? color;
  final String? fallbackRoute;
  final bool hideWhenNoBack;
  final bool
  clearStackFallback; // when true, use clear-stack navigation helpers for the fallback

  /// If `clearStackFallback` is true, the widget will call NavigationHelper's
  /// clear-stack methods (if the fallbackRoute matches a known login path).
  /// This prevents the user from returning via back button.

  const AppBackButton({
    super.key,
    this.size = 24,
    this.fallbackRoute,
    this.hideWhenNoBack = false,
    this.clearStackFallback = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    // If there is nothing to pop and we should hide, return empty space
    if (!canPop && hideWhenNoBack && fallbackRoute == null) {
      return const SizedBox.shrink();
    }

    return IconButton(
      tooltip: 'Back',
      onPressed: () {
        // Try to pop safely. GoRouter throws when there is nothing to pop, so
        // catch and fallback to a safe route instead.
        try {
          if (context.canPop()) {
            context.pop();
            return;
          }
        } catch (_) {
          // ignore and fallback below
        }

        // If a fallback route was provided, use it; otherwise use the app landing
        final safeFallback = fallbackRoute ?? Routes.landing;

        if (clearStackFallback) {
          // Use known clear-stack helpers for common login paths
          switch (safeFallback) {
            case Routes.authCustomerLogin:
              NavigationHelper.goToCustomerLoginClear(context);
              return;
            case Routes.authEmployeeLogin:
              NavigationHelper.goToEmployeeLoginClear(context);
              return;
            case Routes.authManagerLogin:
              NavigationHelper.goToManagerLoginClear(context);
              return;
            default:
              // No special helper available; replace the location with the fallback
              try {
                context.go(safeFallback);
              } catch (_) {
                // As a last resort, try to pop silently; if that also fails, nothing we can do
                try {
                  context.pop();
                } catch (_) {}
              }
              return;
          }
        }

        // Normal fallback navigation
        try {
          context.go(safeFallback);
        } catch (_) {
          // ignore navigation errors
        }
      },
      icon: Icon(
        Icons.arrow_back,
        size: size,
        color: color ?? const Color(0xFF0066CC).withAlpha((01 * 255).toInt()),
      ),
    );
  }
}
