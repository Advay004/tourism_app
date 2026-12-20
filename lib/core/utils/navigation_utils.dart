import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/nav_provider.dart';

class AppNavigation {
  /// Safely pushes a new route after the current frame completes.
  /// Prevents MouseTracker assertions on desktop platforms.
  static void push(BuildContext context, String route, {Object? extra}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.push(route, extra: extra);
      }
    });
  }

  /// Safely pops the top route after the current frame completes.
  static void pop(BuildContext context, [Object? result]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && Navigator.canPop(context)) {
        Navigator.pop(context, result);
      }
    });
  }

  /// Safely navigates using go_router context.go
  static void go(BuildContext context, String route, {Object? extra}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.go(route, extra: extra);
      }
    });
  }

  /// Safely switches bottom navigation tab index
  static void changeTab(WidgetRef ref, int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(bottomNavIndexProvider.notifier).state = index;
    });
  }
}

/// Custom App Bar back button widget that uses safe navigation to prevent MouseTracker errors on desktop
class SafeBackButton extends StatelessWidget {
  final Color? color;
  const SafeBackButton({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.arrow_back_ios_new_rounded, color: color ?? Colors.white, size: 20),
      onPressed: () => AppNavigation.pop(context),
    );
  }
}
