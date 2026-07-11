import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../models/attendance_log.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../widgets/digital_clock.dart';
import '../../widgets/glass_card.dart';
import 'late_reason_sheet.dart';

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

  void _openCalendar() {
    final logs = ref.read(attendanceHistoryProvider).valueOrNull ?? const [];
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => _CalendarSheet(logs: logs),
    );
  }

  Future<void> _checkIn(String mode) async {
    setState(() => _busy = true);
    try {
      // Capture real location (best-effort — don't block check-in if it fails).
      String location = 'Location unavailable';
      bool verified = false;
      try {
        final loc = await ref.read(locationServiceProvider).current();
        location = loc.place;
        verified = loc.verified;
      } catch (e) {
        _snack('Location: $e', bg: AppColors.amber);
      }

      String? reason;
      if (AttendanceController.isLateNow) {
        if (!mounted) return;
        reason = await showLateReasonSheet(context);
        if (reason == null) {
          setState(() => _busy = false);
          return;
        }
      }
      final tag = verified ? '$location ✓' : location;
      await ref.read(attendanceControllerProvider).checkIn(mode: mode, lateReason: reason, location: tag);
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
                  GestureDetector(
                    onTap: _openCalendar,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(R.sm),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: const Icon(Icons.calendar_today_outlined, color: AppColors.textSubtle, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              // Clock card
              const GlassCard(
                radius: R.xl,
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(child: DigitalClock()),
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
                  const Eyebrow('Summary & Status'),
                  Row(children: [
                    Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    const Eyebrow('Live Tracking', color: AppColors.textSubtle),
                  ]),
                ],
              ),
              const SizedBox(height: 12),
              _locationCard(active),
              const SizedBox(height: 12),
              Row(children: [
                _stat('Work', _fmtH(active?.worked), Icons.timer_outlined, AppColors.primary, AppColors.primarySoft),
                const SizedBox(width: 12),
                _stat('Overtime', _fmtOvertime(active?.worked), Icons.trending_up, AppColors.amber, AppColors.amberSoft),
                const SizedBox(width: 12),
                _stat('Break', _fmtBreak(active), Icons.coffee_outlined, AppColors.purple, AppColors.purpleSoft),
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
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(R.lg),
          border: Border.all(color: filled ? AppColors.primary : AppColors.border),
          boxShadow: filled
              ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 12))]
              : AppColors.cardShadow,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Faint watermark icon in the corner (matches Figma).
            Positioned(
              top: -12,
              right: -14,
              child: Icon(icon,
                  size: 92,
                  color: (filled ? Colors.white : AppColors.primary).withValues(alpha: 0.10)),
            ),
            Column(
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

  // Location card: stored place when checked in, else live GPS + verify badge.
  Widget _locationCard(AttendanceLog? active) {
    Widget row(IconData icon, String label, Widget trailing) => GlassCard(
          padding: const EdgeInsets.all(16),
          radius: R.md,
          child: Row(children: [
            const IconChip(icon: Icons.location_on_outlined, color: AppColors.primary, bg: AppColors.primarySoft),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow('Verified Location'),
                  const SizedBox(height: 2),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                ],
              ),
            ),
            trailing,
          ]),
        );

    if (active != null) {
      final place = active.location ?? 'Unknown';
      final verified = place.endsWith('✓');
      return row(Icons.location_on_outlined, place.replaceAll(' ✓', ''),
          verified ? const StatusBadgePill(text: 'Verified', color: AppColors.green) : const SizedBox.shrink());
    }

    final locAsync = ref.watch(currentLocationProvider);
    return locAsync.when(
      loading: () => row(Icons.location_searching, 'Detecting…',
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
      error: (e, _) => GestureDetector(
        onTap: () => ref.invalidate(currentLocationProvider),
        child: row(Icons.location_off_outlined, 'Tap to enable location',
            const Icon(Icons.refresh, size: 18, color: AppColors.textMuted)),
      ),
      data: (r) => row(Icons.location_on_outlined, r.place,
          StatusBadgePill(text: r.verified ? 'Verified' : 'Outside', color: r.verified ? AppColors.green : AppColors.amber)),
    );
  }

  String _fmtH(Duration? d) {
    if (d == null || d.isNegative) return '0.0h';
    final h = d.inMinutes / 60.0;
    return '${h.toStringAsFixed(1)}h';
  }

  // Overtime = worked beyond a standard 8h day.
  String _fmtOvertime(Duration? d) {
    if (d == null) return '0.0h';
    final over = d.inMinutes - 8 * 60;
    if (over <= 0) return '0.0h';
    return '${(over / 60.0).toStringAsFixed(1)}h';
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

/// Monthly summary modal (present/late) — matches the Figma calendar sheet.
class _CalendarSheet extends StatelessWidget {
  final List<AttendanceLog> logs;
  const _CalendarSheet({required this.logs});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leadingBlanks = first.weekday % 7; // Sun=0

    // Map day-of-month -> status for this month.
    final status = <int, String>{};
    for (final l in logs) {
      if (l.checkIn.year == now.year && l.checkIn.month == now.month) {
        status[l.checkIn.day] = l.isLate ? 'late' : 'present';
      }
    }
    final presentCount = status.values.where((s) => s == 'present').length;
    final lateCount = status.values.where((s) => s == 'late').length;

    final cells = <Widget>[];
    for (var i = 0; i < leadingBlanks; i++) {
      cells.add(const SizedBox());
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final s = status[d];
      final isToday = d == now.day;
      Color bg = Colors.transparent, fg = AppColors.textSubtle;
      if (isToday) {
        bg = AppColors.primary;
        fg = Colors.white;
      } else if (s == 'present') {
        bg = AppColors.greenSoft;
        fg = AppColors.green;
      } else if (s == 'late') {
        bg = AppColors.amberSoft;
        fg = AppColors.amber;
      }
      cells.add(Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Text('$d', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
      ));
    }

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(DateFormat('MMMM yyyy').format(now),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(height: 2),
                    const Eyebrow('Monthly Summary'),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSubtle),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFFF1F3F6)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                  .map((d) => Expanded(
                        child: Center(
                          child: Text(d,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: cells,
            ),
            const SizedBox(height: 18),
            Row(children: [
              _summary('Present', '$presentCount Days', AppColors.green),
              const SizedBox(width: 12),
              _summary('Late', '$lateCount Days', AppColors.amber),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _summary(String label, String value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFF7F8FA), borderRadius: BorderRadius.circular(R.md), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(label),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        ),
      );
}
