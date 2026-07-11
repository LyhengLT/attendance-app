import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/login_screen.dart';
import '../screens/employee/employee_shell.dart';
import '../screens/employee/dashboard_screen.dart';
import '../screens/employee/attendance_history_screen.dart';
import '../screens/employee/request_hub_screen.dart';
import '../screens/employee/profile_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_terminal_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthRefresh(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    routes: [
      GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),

      // Everything authenticated lives under the role-aware shell.
      ShellRoute(
        builder: (_, __, child) => EmployeeShell(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/history', builder: (_, __) => const AttendanceHistoryScreen()),
          GoRoute(path: '/requests', builder: (_, __) => const RequestHubScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardScreen()),
          GoRoute(path: '/admin/terminal', builder: (_, __) => const AdminTerminalScreen()),
        ],
      ),
    ],
    redirect: (context, state) {
      final loggedIn = ref.read(sessionProvider) != null;
      final loc = state.matchedLocation;
      final goingToLogin = loc == '/login';
      final atSplash = loc == '/';

      // Hold on the splash until its minimum display time elapses.
      if (atSplash && !ref.read(splashCompleteProvider)) return null;

      if (!loggedIn) return goingToLogin ? null : '/login';

      final profile = ref.read(profileProvider).valueOrNull;
      // Profile may be transiently null while reloading (e.g. after a profile
      // update invalidates it). Don't yank the navigation stack — just stay.
      if (profile == null) return null;
      final isAdmin = profile.isAdmin;

      if (goingToLogin || atSplash) return isAdmin ? '/admin' : '/dashboard';

      // Guards
      final inAdmin = loc.startsWith('/admin');
      if (inAdmin && !isAdmin) return '/dashboard';
      final inEmployeeHome = loc == '/dashboard' || loc == '/history';
      if (inEmployeeHome && isAdmin) return '/admin';

      return null;
    },
  );
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    _sub = ref.listen(authStateProvider, (_, __) => notifyListeners());
    _sub2 = ref.listen(profileProvider, (_, __) => notifyListeners());
    _sub3 = ref.listen(splashCompleteProvider, (_, __) => notifyListeners());
  }
  late final ProviderSubscription _sub;
  late final ProviderSubscription _sub2;
  late final ProviderSubscription _sub3;

  @override
  void dispose() {
    _sub.close();
    _sub2.close();
    _sub3.close();
    super.dispose();
  }
}
