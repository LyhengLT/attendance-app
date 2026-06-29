import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';

class _NavItem {
  final String route;
  final IconData icon;
  final String label;
  const _NavItem(this.route, this.icon, this.label);
}

const _employeeNav = [
  _NavItem('/dashboard', Icons.home_rounded, 'Home'),
  _NavItem('/history', Icons.receipt_long_rounded, 'Logs'),
  _NavItem('/requests', Icons.description_rounded, 'Hub'),
  _NavItem('/profile', Icons.person_rounded, 'Self'),
];

const _adminNav = [
  _NavItem('/admin', Icons.home_rounded, 'Home'),
  _NavItem('/requests', Icons.description_rounded, 'Hub'),
  _NavItem('/admin/terminal', Icons.shield_rounded, 'HQ'),
  _NavItem('/profile', Icons.person_rounded, 'Self'),
];

/// Floating white pill bottom nav, role-aware.
class EmployeeShell extends ConsumerWidget {
  final Widget child;
  const EmployeeShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(profileProvider).valueOrNull?.isAdmin ?? false;
    final items = isAdmin ? _adminNav : _employeeNav;
    final loc = GoRouterState.of(context).matchedLocation;

    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.bg,
      body: child,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(R.md),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: items.map((it) {
              final active = loc == it.route;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.go(it.route),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primarySoft : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(it.icon,
                          size: 22, color: active ? AppColors.primary : AppColors.textMuted),
                    ),
                    const SizedBox(height: 3),
                    Text(it.label.toUpperCase(),
                        style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: active ? AppColors.primary : AppColors.textMuted)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
