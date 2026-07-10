import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../models/attendance_log.dart';
import '../../providers/attendance_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/status_badge.dart';

class AttendanceHistoryScreen extends ConsumerStatefulWidget {
  const AttendanceHistoryScreen({super.key});
  @override
  ConsumerState<AttendanceHistoryScreen> createState() => _State();
}

class _State extends ConsumerState<AttendanceHistoryScreen> {
  int _month = DateTime.now().month;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(attendanceHistoryProvider);

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: history.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (all) {
              final logs = all.where((l) => l.checkIn.month == _month).toList();
              final days = logs.length;
              final avg = logs.isEmpty
                  ? 0.0
                  : logs.map((l) => l.worked.inMinutes / 60.0).reduce((a, b) => a + b) / logs.length;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Activity Logs',
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text)),
                          SizedBox(height: 2),
                          Eyebrow('Track your performance'),
                        ],
                      ),
                      IconChip(icon: Icons.download_outlined, color: AppColors.primary, bg: AppColors.primarySoft),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Month chips
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: List.generate(12, (i) {
                        final m = i + 1;
                        final sel = m == _month;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _month = m),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: sel ? AppColors.primary : AppColors.surface,
                                borderRadius: BorderRadius.circular(R.sm),
                                border: Border.all(color: sel ? AppColors.primary : AppColors.border),
                              ),
                              child: Text(DateFormat('MMM').format(DateTime(2026, m)).toUpperCase(),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                      color: sel ? Colors.white : AppColors.textMuted)),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(children: [
                    _statCard('Days', '$days', Icons.calendar_today_outlined, AppColors.primary, AppColors.primarySoft),
                    const SizedBox(width: 14),
                    _statCard('Avg.', '${avg.toStringAsFixed(1)}h', Icons.schedule, AppColors.amber, AppColors.amberSoft),
                  ]),
                  const SizedBox(height: 22),
                  const Eyebrow('Daily Records'),
                  const SizedBox(height: 12),
                  if (logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No records this month', style: TextStyle(color: AppColors.textMuted))),
                    )
                  else
                    ...logs.asMap().entries.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _row(e.value)
                              .animate()
                              .fadeIn(delay: (e.key * 35).ms, duration: 250.ms)
                              .slideX(begin: 0.04, end: 0),
                        )),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color, Color bg) {
    return Expanded(
      child: GlassCard(
        radius: R.lg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              IconChip(icon: icon, color: color, bg: bg, size: 34),
              const SizedBox(width: 8),
              Eyebrow(label),
            ]),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.text)),
          ],
        ),
      ),
    );
  }

  // Figma timeline row: date badge (MMM / dd) + "in — out" + duration & type dots.
  Widget _row(AttendanceLog log) {
    final inT = DateFormat('hh:mm a').format(log.checkIn);
    final outT = log.checkOut == null ? '--:--' : DateFormat('hh:mm a').format(log.checkOut!);
    final dur = log.checkOut == null ? 'In progress' : '${(log.worked.inMinutes / 60).floor()}h ${(log.worked.inMinutes % 60).toString().padLeft(2, '0')}m';
    final absent = log.status == 'absent';
    final dot = log.isLate ? AppColors.amber : (absent ? AppColors.red : AppColors.green);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: R.lg,
      child: Row(
        children: [
          // Date badge
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: absent ? AppColors.redSoft : const Color(0xFFF3F5F8),
              borderRadius: BorderRadius.circular(R.sm),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(DateFormat('MMM').format(log.checkIn).toUpperCase(),
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, height: 1, letterSpacing: 0.3, color: absent ? AppColors.red : AppColors.textMuted)),
                const SizedBox(height: 3),
                Text(DateFormat('dd').format(log.checkIn),
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1, color: absent ? AppColors.red : AppColors.text)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text('$inT — $outT',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                  ),
                  const SizedBox(width: 8),
                  Container(width: 6, height: 6, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.schedule, size: 12, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(dur.toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: AppColors.textMuted)),
                  const SizedBox(width: 12),
                  Container(width: 4, height: 4, decoration: BoxDecoration(color: log.isRemote ? AppColors.indigo : AppColors.primary, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text((log.isRemote ? 'Remote' : 'Office').toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: AppColors.textMuted)),
                ]),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _time(IconData icon, String label, String value, Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(R.sm)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.5)),
            Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.text)),
          ],
        ),
      ),
    );
  }
}
