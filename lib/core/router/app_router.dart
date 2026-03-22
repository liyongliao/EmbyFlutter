// ============================================================
// App Router
// ============================================================
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:emby_theater/presentation/providers/auth_provider.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';
import 'package:emby_theater/presentation/screens/server_setup/server_setup_screen.dart';
import 'package:emby_theater/presentation/screens/login/login_screen.dart';
import 'package:emby_theater/presentation/screens/home/home_screen.dart';
import 'package:emby_theater/presentation/screens/library/library_screen.dart';
import 'package:emby_theater/presentation/screens/detail/detail_screen.dart';
import 'package:emby_theater/presentation/screens/player/player_screen.dart';
import 'package:emby_theater/presentation/screens/search/search_screen.dart';
import 'package:emby_theater/presentation/screens/downloads/downloads_screen.dart';
import 'package:emby_theater/presentation/screens/home/main_shell.dart';

// Route names
class AppRoutes {
  static const String serverSetup = '/server-setup';
  static const String login = '/login';
  static const String home = '/home';
  static const String library = '/library';
  static const String detail = '/detail';
  static const String player = '/player';
  static const String search = '/search';
  static const String downloads = '/downloads';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);
  final servers = ref.watch(serverListProvider);

  return GoRouter(
    initialLocation: AppRoutes.home,
    redirect: (context, state) {
      final hasServer = servers.isNotEmpty;
      final isAuthenticated = authState.isAuthenticated;
      final path = state.uri.path;

      // No server configured → server setup
      if (!hasServer && path != AppRoutes.serverSetup) {
        return AppRoutes.serverSetup;
      }

      // Has server but not logged in → login
      if (hasServer && !isAuthenticated && path != AppRoutes.login) {
        return AppRoutes.login;
      }

      // Already authenticated → go to home
      if (isAuthenticated &&
          (path == AppRoutes.serverSetup || path == AppRoutes.login)) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.serverSetup,
        builder: (ctx, state) => const ServerSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (ctx, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (ctx, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (ctx, state) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.search,
              builder: (ctx, state) => const SearchScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.downloads,
              builder: (ctx, state) => const DownloadsScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '${AppRoutes.library}/:libraryId',
        builder: (ctx, state) => LibraryScreen(
          libraryId: state.pathParameters['libraryId']!,
          libraryName: state.uri.queryParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '${AppRoutes.detail}/:itemId',
        builder: (ctx, state) => DetailScreen(
          itemId: state.pathParameters['itemId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.player,
        builder: (ctx, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PlayerScreen(
            itemId: extra['itemId'] as String,
            title: extra['title'] as String,
            mediaSourceId: extra['mediaSourceId'] as String?,
            startPositionTicks: extra['startPositionTicks'] as int?,
          );
        },
      ),
    ],
  );
});
