import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../models/attendance_log.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/social_auth_provider.dart';
import '../../widgets/digital_clock.dart';
import '../../widgets/glass_card.dart';
import 'late_reason_sheet.dart';

const _kLocation = 'Office HQ - Zone A';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _busy = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Refresh once a second so break/work timers advance.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _snack(String m, {Color? bg}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: bg));
  }

  Future<void> _checkIn(String mode) async {
    setState(() => _busy = true);
    try {
      String? reason;
      if (AttendanceController.isLateNow) {
        reason = await showLateReasonSheet(context);
        if (reason == null) {
          setState(() => _busy = false);
          return;
        }
      }
      await ref.read(attendanceControllerProvider).checkIn(mode: mode, lateReason: reason, location: _kLocation);
      _snack(mode == 'remote' ? 'Checked in — Remote ✓' : 'Checked in — Office ✓', bg: AppColors.green);
    } catch (e) {
      _snack(e.toString(), bg: AppColors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkOut(AttendanceLog log) async {
    if (log.onBreak) {
      _snack('End your break before checking out.', bg: AppColors.amber);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(attendanceControllerProvider).checkOut(log);
      _snack('Checked out. Goodbye! 👋');
    } catch (e) {
      _snack(e.toString(), bg: AppColors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleBreak(AttendanceLog log) async {
    try {
      final c = ref.read(attendanceControllerProvider);
      if (log.onBreak) {
        await c.endBreak(log);
        _snack('Break ended. Back to work!', bg: AppColors.green);
      } else {
        await c.startBreak(log.id);
        _snack('Break started ☕', bg: AppColors.amber);
      }
    } catch (e) {
      _snack(e.toString(), bg: AppColors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final activeAsync = ref.watch(activeAttendanceProvider);
    final active = activeAsync.valueOrNull;
    final name = (profile?.fullName.isNotEmpty ?? false) ? profile!.fullName : 'there';

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
            children: [
              // Header
              Row(
                children: [
                  _Avatar(url: profile?.avatarUrl, active: active != null),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow('Welcome Back', color: AppColors.primary.withValues(alpha: 0.6)),
                        const SizedBox(height: 2),
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sign out',
                    onPressed: () async {
                      await ref.read(socialAuthProvider).signOut();
                      await ref.read(authControllerProvider).signOut();
                    },
                    icon: const Icon(Icons.logout, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              // Clock card
              GlassCard(
                radius: R.xl,
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: const Center(child: DigitalClock()),
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 22),
              // Action area
              if (active == null)
                _checkInButtons()
              else
                _activeCard(active),
              const SizedBox(height: 24),
              // Summary
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Eyebrow('Summary & Status'),
                  Row(children: [
                    Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Eyebrow('Live Tracking', color: AppColors.textSubtle),
                  ]),
                ],
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.all(16),
                radius: R.md,
                child: Row(children: [
                  const IconChip(icon: Icons.location_on_outlined, color: AppColors.primary, bg: AppColors.primarySoft),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow('Verified Location'),
                        const SizedBox(height: 2),
                        Text(active?.location ?? (active != null ? _kLocation : 'Not checked in'),
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                _stat('Work', _fmtH(active?.worked), Icons.timer_outlined, AppColors.primary, AppColors.primarySoft),
                const SizedBox(width: 12),
                _stat('Break', _fmtBreak(active), Icons.coffee_outlined, AppColors.purple, AppColors.purpleSoft),
                const SizedBox(width: 12),
                _stat('Mode', active == null ? '—' : (active.isRemote ? 'Remote' : 'Office'),
                    Icons.work_outline, AppColors.amber, AppColors.amberSoft),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ---- check-in (office/remote) ----
  Widget _checkInButtons() {
    return Row(
      children: [
        Expanded(
          child: _bigButton(
            label: 'Office\nCheck In',
            sub: 'Start Day',
            icon: Icons.business_center_outlined,
            filled: false,
            onTap: _busy ? null : () => _checkIn('office'),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _bigButton(
            label: 'Remote\nCheck In',
            sub: 'From Home',
            icon: Icons.home_outlined,
            filled: true,
            onTap: _busy ? null : () => _checkIn('remote'),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 250.ms).scale(begin: const Offset(0.97, 0.97));
  }

  Widget _bigButton({
    required String label,
    required String sub,
    required IconData icon,
    required bool filled,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 184,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(R.lg),
          border: Border.all(color: filled ? AppColors.primary : AppColors.border),
          boxShadow: filled
              ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 12))]
              : AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconChip(
              icon: icon,
              color: filled ? Colors.white : AppColors.primary,
              bg: filled ? Colors.white.withValues(alpha: 0.2) : AppColors.primarySoft,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 18, height: 1.1, fontWeight: FontWeight.w800, color: filled ? Colors.white : AppColors.text)),
                const SizedBox(height: 4),
                Eyebrow(sub, color: filled ? Colors.white.withValues(alpha: 0.7) : AppColors.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---- active (working / on break) ----
  Widget _activeCard(AttendanceLog log) {
    final onBreak = log.onBreak;
    return GlassCard(
      radius: R.xl,
      child: Column(
        children: [
          Row(
            children: [
              IconChip(
                icon: onBreak ? Icons.coffee : (log.isRemote ? Icons.home : Icons.business_center),
                color: onBreak ? AppColors.amber : AppColors.green,
                bg: onBreak ? AppColors.amberSoft : AppColors.greenSoft,
                size: 54,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(onBreak ? 'On Break' : (log.isRemote ? 'Working Remotely' : 'Working at Office'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(height: 2),
                    Eyebrow(onBreak
                        ? 'Duration ${_fmtBreak(log)}'
                        : 'Since ${DateFormat('hh:mm a').format(log.checkIn)}'),
                  ],
                ),
              ),
              StatusBadgePill(text: onBreak ? 'Break' : 'Active', color: onBreak ? AppColors.amber : AppColors.green),
            ],
          ),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: _smallBtn(
                label: onBreak ? 'End Break' : 'Take Break',
                icon: onBreak ? Icons.check_circle_outline : Icons.coffee_outlined,
                color: onBreak ? Colors.white : AppColors.textSubtle,
                bg: onBreak ? AppColors.primary : const Color(0xFFF1F3F6),
                onTap: () => _toggleBreak(log),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _smallBtn(
                label: 'Check Out',
                icon: Icons.logout,
                color: AppColors.red,
                bg: AppColors.redSoft,
                onTap: _busy ? null : () => _checkOut(log),
              ),
            ),
          ]),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }

  Widget _smallBtn({required String label, required IconData icon, required Color color, required Color bg, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(R.md)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(label.toUpperCase(),
                style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon, Color color, Color bg) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        radius: R.md,
        child: Column(
          children: [
            IconChip(icon: icon, color: color, bg: bg, size: 40),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 2),
            Eyebrow(label),
          ],
        ),
      ),
    );
  }

  String _fmtH(Duration? d) {
    if (d == null || d.isNegative) return '0.0h';
    final h = d.inMinutes / 60.0;
    return '${h.toStringAsFixed(1)}h';
  }

  String _fmtBreak(AttendanceLog? log) {
    if (log == null) return '0m';
    var secs = log.breakSeconds;
    if (log.breakStart != null) secs += DateTime.now().difference(log.breakStart!).inSeconds;
    if (secs < 60) return '${secs}s';
    return '${(secs / 60).floor()}m';
  }
}

class _Avatar extends StatelessWidget {
  final String? url;
  final bool active;
  const _Avatar({required this.url, required this.active});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white, width: 2),
            image: (url != null && url!.isNotEmpty)
                ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover)
                : null,
          ),
          child: (url == null || url!.isEmpty)
              ? const Icon(Icons.person, color: AppColors.primary)
              : null,
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: active ? AppColors.green : AppColors.textMuted,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tiny status pill (uppercase) used on the active card.
class StatusBadgePill extends StatelessWidget {
  final String text;
  final Color color;
  const StatusBadgePill({super.key, required this.text, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(text.toUpperCase(),
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
      );
}
