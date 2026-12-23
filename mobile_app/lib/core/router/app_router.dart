import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/books/book_details_screen.dart';
import '../../screens/cart/cart_screen.dart';
import '../../screens/cart/checkout_screen.dart';
import '../../screens/favorites/favorites_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/manager/book_form_screen.dart';
import '../../screens/manager/manage_books_screen.dart';
import '../../screens/manager/manage_orders_screen.dart';
import '../../screens/manager/manager_dashboard_screen.dart';
import '../../screens/manager/reports_screen.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/orders/order_details_screen.dart';
import '../../screens/orders/orders_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/search/search_screen.dart';
import '../../screens/shell/app_shell.dart';
import '../../screens/splash/splash_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final onSplash = location == '/splash';
      final onAuthRoute = location == '/login' || location == '/register';

      switch (auth.status) {
        case AuthStatus.unknown:
          return onSplash ? null : '/splash';

        case AuthStatus.unauthenticated:
          // On the web there is no public sign-up: managers only.
          if (kIsWeb && location == '/register') return '/login';
          return onAuthRoute ? null : '/login';

        case AuthStatus.authenticated:
          if (auth.isManager) {
            if (onSplash || onAuthRoute) return '/manager/dashboard';

            const borrowerOnly = [
              '/home',
              '/search',
              '/favorites',
              '/orders',
              '/cart',
              '/checkout',
            ];
            final inBorrowerArea = borrowerOnly.any(
              (path) => location == path || location.startsWith('$path/'),
            );

            return inBorrowerArea ? '/manager/dashboard' : null;
          }

          // Borrowers cannot use the web dashboard.
          if (kIsWeb) return '/login';
          if (onSplash || onAuthRoute) return '/home';
          if (location.startsWith('/manager')) return '/home';
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (context, state) => const OrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/dashboard',
                builder: (context, state) => const ManagerDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/books',
                builder: (context, state) => const ManageBooksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/orders',
                builder: (context, state) => const ManageOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/book/:id',
        builder: (context, state) => BookDetailsScreen(
          bookId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/order/:id',
        builder: (context, state) => OrderDetailsScreen(
          orderId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/manager/books/form',
        builder: (context, state) => BookFormScreen(
          bookId: int.tryParse(state.uri.queryParameters['id'] ?? ''),
        ),
      ),
    ],
  );
}
