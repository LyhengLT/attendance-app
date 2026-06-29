import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/social_auth_provider.dart';
import '../../widgets/glass_card.dart';

/// Admin "Executive Dashboard" home (/admin).
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(allProfilesProvider);
    ref.watch(allAttendanceProvider);
    ref.watch(allRequestsProvider);

    final s = ref.watch(adminSummaryProvider);
    final trend = ref.watch(weeklyTrendProvider);
    final eff = ref.watch(efficiencyProvider);
    final rows = ref.watch(employeeStatusProvider);
    final profile = ref.watch(profileProvider).valueOrNull;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow('Executive Dashboard', color: AppColors.primary.withValues(alpha: 0.6)),
                        const SizedBox(height: 2),
                        Text('Welcome, ${profile?.fullName.split(' ').first ?? 'Admin'}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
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
              const SizedBox(height: 18),
              // Hero efficiency card
              Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(R.xl),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 30, offset: const Offset(0, 16))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.track_changes, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Eyebrow('Operational Efficiency', color: Colors.white.withValues(alpha: 0.8)),
                    ]),
                    const SizedBox(height: 18),
                    Text('${eff.toStringAsFixed(1)}%',
                        style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
                    const SizedBox(height: 6),
                    Text('On-time share of this week’s check-ins',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 18),
              // Summary cards
              Row(children: [
                _summary('Present', s.present, Icons.how_to_reg, AppColors.green, AppColors.greenSoft),
                const SizedBox(width: 12),
                _summary('Late', s.late, Icons.timelapse, AppColors.amber, AppColors.amberSoft),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _summary('On Leave', s.onLeave, Icons.beach_access, AppColors.purple, AppColors.purpleSoft),
                const SizedBox(width: 12),
                _summary('Pending', s.pending, Icons.pending_actions, AppColors.primary, AppColors.primarySoft),
              ]),
              const SizedBox(height: 20),
              // Chart
              GlassCard(
                radius: R.xl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('Weekly Volume', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                        Icon(Icons.trending_up, color: AppColors.green, size: 20),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Eyebrow('Check-ins · last 7 days'),
                    const SizedBox(height: 18),
                    SizedBox(height: 180, child: _Chart(trend: trend)),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                      _Legend(AppColors.primary, 'On time'),
                      SizedBox(width: 20),
                      _Legend(AppColors.amber, 'Late'),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Eyebrow('Live Employee Status'),
                  TextButton.icon(
                    onPressed: () => context.go('/admin/terminal'),
                    icon: const Icon(Icons.shield_outlined, size: 16),
                    label: const Text('Terminal'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: Text('No employees yet', style: TextStyle(color: AppColors.textMuted))),
                )
              else
                ...rows.map((r) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _statusRow(r))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(String label, int value, IconData icon, Color color, Color bg) {
    return Expanded(
      child: GlassCard(
        radius: R.lg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconChip(icon: icon, color: color, bg: bg, size: 42),
            const SizedBox(height: 12),
            Text('$value', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.text)),
            Eyebrow(label),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(EmployeeStatusRow r) {
    final (color, bg) = switch (r.status) {
      EmployeeStatus.active => (AppColors.green, AppColors.greenSoft),
      EmployeeStatus.remote => (AppColors.indigo, AppColors.indigoSoft),
      EmployeeStatus.late => (AppColors.amber, AppColors.amberSoft),
      EmployeeStatus.onLeave => (AppColors.purple, AppColors.purpleSoft),
      EmployeeStatus.absent => (AppColors.red, AppColors.redSoft),
    };
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: R.md,
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primarySoft,
          backgroundImage: (r.profile.avatarUrl != null && r.profile.avatarUrl!.isNotEmpty)
              ? NetworkImage(r.profile.avatarUrl!)
              : null,
          child: (r.profile.avatarUrl == null || r.profile.avatarUrl!.isEmpty)
              ? Text(r.profile.initials, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 13))
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.profile.fullName.isEmpty ? r.profile.email : r.profile.fullName,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
              Text(r.profile.department ?? '—',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
          child: Text(r.label.toUpperCase(),
              style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
        ),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend(this.color, this.label);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Eyebrow(label, color: AppColors.textSubtle),
      ]);
}

class _Chart extends StatelessWidget {
  final List<DayCount> trend;
  const _Chart({required this.trend});

  @override
  Widget build(BuildContext context) {
    final maxY = (trend.map((d) => d.total).fold<int>(0, (a, b) => a > b ? a : b) + 2).toDouble();
    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true, drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= trend.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(DateFormat('E').format(trend[i].day),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.w700)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < trend.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: trend[i].total.toDouble(),
                width: 18,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                rodStackItems: [
                  BarChartRodStackItem(0, trend[i].onTime.toDouble(), AppColors.primary),
                  BarChartRodStackItem(trend[i].onTime.toDouble(), trend[i].total.toDouble(), AppColors.amber),
                ],
              ),
            ]),
        ],
      ),
    );
  }
}
