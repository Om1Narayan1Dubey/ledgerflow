import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod/src/framework.dart';
import 'core/router/app_router.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

/// Starts the LedgerFlow application.
void main() {
  runApp(const ProviderScope(child: LedgerFlowApp()));
}

class LedgerFlowApp extends ConsumerWidget {
  const LedgerFlowApp({super.key});

  /// Builds the root app widget with the selected theme and router.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode currentThemeMode = ref.watch(themeModeProvider as ProviderListenable<ThemeMode>);

    final GoRouter router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'LedgerFlow',

      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: currentThemeMode,
      routerConfig: router,
    );
  }
}
