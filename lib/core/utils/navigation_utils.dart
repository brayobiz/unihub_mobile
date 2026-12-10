import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Navigation Smoothness Utility
/// Provides debounced push navigation to prevent duplicate route pushes on rapid double taps,
/// and safe pop navigation to preserve the navigation stack.
class NavigationUtils {
  static DateTime? _lastNavigationTime;
  static const Duration _debounceInterval = Duration(milliseconds: 500);

  /// Pushes a route only if another navigation event was not triggered within [_debounceInterval].
  static Future<T?> pushDebounced<T extends Object?>(
    BuildContext context,
    String location, {
    Object? extra,
  }) async {
    final now = DateTime.now();
    if (_lastNavigationTime != null &&
        now.difference(_lastNavigationTime!) < _debounceInterval) {
      return null;
    }
    _lastNavigationTime = now;
    return context.push<T>(location, extra: extra);
  }

  /// Safely pops the top route if possible, or falls back to [fallbackRoute] if top-level.
  static void safePop(BuildContext context, {String fallbackRoute = '/main'}) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallbackRoute);
    }
  }
}
