import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/accounts/dashboard_screen.dart';
import '../../features/transactions/transactions_screen.dart';
import 'app_shell.dart';
import '../../features/budgets/budgets_screen.dart';

/// Creates the app router and connects each bottom-navigation tab to a route.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',

    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },

        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budgets',
                builder: (context, state) => const _TabPlaceholder(
                  title: 'Budgets',
                  subtitle: 'Your monthly category budgets will live here.',
                ),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budgets',
                builder: (context, state) => const BudgetsScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (context, state) => const _TabPlaceholder(
                  title: 'Analytics',
                  subtitle: 'Your charts and PDF statements will live here.',
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder({required this.title, required this.subtitle});

  final String title;

  final String subtitle;

  /// Shows the title and short message for a tab that is not built yet.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),

            const SizedBox(height: 8),

            Text(subtitle, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
