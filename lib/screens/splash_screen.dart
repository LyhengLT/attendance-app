import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../providers/auth_provider.dart';

/// Branded splash. Shows for a minimum time, then flips [splashCompleteProvider]
/// so the router redirect can move on to login / dashboard.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // keep auth + profile warming while the splash shows
    ref.read(sessionProvider);
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (mounted) ref.read(splashCompleteProvider.notifier).state = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          // soft decorative circles
          Positioned(
            top: -80,
            right: -60,
            child: _blob(220, Colors.white.withValues(alpha: 0.10)),
          ),
          Positioned(
            bottom: -70,
            left: -50,
            child: _blob(190, Colors.white.withValues(alpha: 0.08)),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 30, offset: const Offset(0, 16)),
                    ],
                  ),
                  child: const Icon(Icons.access_time_filled_rounded, size: 54, color: AppColors.primary),
                ).animate().scale(duration: 550.ms, curve: Curves.easeOutBack),
                const SizedBox(height: 24),
                const Text('Attendance Pro',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white))
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 500.ms),
                const SizedBox(height: 8),
                Text('Verified attendance, made simple',
                        style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.85)))
                    .animate()
                    .fadeIn(delay: 350.ms, duration: 500.ms),
                const SizedBox(height: 40),
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 34,
            left: 0,
            right: 0,
            child: Center(
              child: Text('Group 5',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.75), letterSpacing: 1.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blob(double d, Color c) =>
      Container(width: d, height: d, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}
