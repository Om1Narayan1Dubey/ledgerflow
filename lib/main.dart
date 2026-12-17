import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

void main() {
  runApp(const ProviderScope(child: LedgerFlowApp()));
}

class LedgerFlowApp extends ConsumerWidget {
  const LedgerFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode currentThemeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'LedgerFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: currentThemeMode,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('LedgerFlow'),

          actions: [
            IconButton(
              icon: Icon(
                currentThemeMode == ThemeMode.dark
                    ? Icons.light_mode
                    : Icons.dark_mode,
              ),
              onPressed: () =>
                  ref.read(themeModeProvider.notifier).toggleTheme(),
            ),
          ],
        ),

        body: const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),

              child: Text(
                'LedgerFlow is live! Tap the icon above to test themes.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
