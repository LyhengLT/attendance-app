import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../models/profile.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/glass_card.dart';

/// Admin "Executive Dashboard" home (/admin) — matches Figma admin-home.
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
    final team = (ref.watch(allProfilesProvider).valueOrNull ?? const <Profile>[])
        .where((p) => p.role == 'employee')
        .take(8)
        .toList();

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
            children: [
              // Header: eyebrow + System Overview + bell/activity
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow('Executive Dashboard', color: AppColors.primary.withValues(alpha: 0.6)),
                        const SizedBox(height: 2),
                        const Text('System Overview',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                      ],
                    ),
                  ),
                  _squareBtn(Icons.notifications_none, false, () {}),
                  const SizedBox(width: 8),
                  _squareBtn(Icons.bolt, true, () => context.go('/admin/terminal')),
                ],
              ),
              const SizedBox(height: 18),
              // Hero efficiency
              _hero(eff),
              const SizedBox(height: 18),
              // Summary rows
              _summaryRow('Active Now', '${s.present}', 'On duty today', Icons.bolt, AppColors.primary, AppColors.primarySoft),
              const SizedBox(height: 12),
              _summaryRow('On Leave', '${s.onLeave}', 'Annual / Sick', Icons.beach_access, AppColors.purple, AppColors.purpleSoft),
              const SizedBox(height: 12),
              _summaryRow('Late Today', '${s.late}', 'Requires review', Icons.warning_amber_rounded, AppColors.amber, AppColors.amberSoft),
              const SizedBox(height: 20),
              // Weekly volume chart
              GlassCard(
                radius: R.xl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Weekly Volume', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                            SizedBox(height: 2),
                            Eyebrow('Employee check-ins'),
                          ],
                        ),
                        const Icon(Icons.trending_up, color: AppColors.green, size: 20),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(height: 170, child: _AreaChart(trend: trend)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Management team
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Eyebrow('Management Team'),
                  TextButton(
                    onPressed: () => context.go('/admin/terminal'),
                    child: const Text('View All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 150,
                child: team.isEmpty
                    ? const Center(child: Text('No employees yet', style: TextStyle(color: AppColors.textMuted)))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: team.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _teamCard(team[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _squareBtn(IconData icon, bool filled, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: filled ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(R.sm),
            border: Border.all(color: filled ? AppColors.primary : AppColors.border),
            boxShadow: filled
                ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 8))]
                : AppColors.cardShadow,
          ),
          child: Icon(icon, color: filled ? Colors.white : AppColors.textSubtle, size: 20),
        ),
      );

  Widget _hero(double eff) => Container(
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(R.xl),
          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 30, offset: const Offset(0, 16))],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(right: -20, top: -20, child: Icon(Icons.bolt, size: 120, color: Colors.white.withValues(alpha: 0.10))),
            Column(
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${eff.toStringAsFixed(1)}%',
                        style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        const Icon(Icons.arrow_upward, color: Color(0xFF86EFAC), size: 15),
                        Text(' on-time', style: TextStyle(color: const Color(0xFF86EFAC), fontWeight: FontWeight.w700, fontSize: 13)),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Attendance performance this week',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(duration: 300.ms);

  Widget _summaryRow(String label, String value, String sub, IconData icon, Color color, Color bg) => GlassCard(
        padding: const EdgeInsets.all(18),
        radius: R.lg,
        child: Row(children: [
          IconChip(icon: icon, color: color, bg: bg, size: 52),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(label),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                Eyebrow(sub, color: AppColors.textMuted),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.border),
        ]),
      );

  Widget _teamCard(Profile p) => Container(
        width: 118,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(R.lg),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primarySoft,
              backgroundImage: (p.avatarUrl?.isNotEmpty ?? false) ? NetworkImage(p.avatarUrl!) : null,
              child: (p.avatarUrl?.isEmpty ?? true)
                  ? Text(p.initials, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))
                  : null,
            ),
            const SizedBox(height: 10),
            Text(p.fullName.isEmpty ? p.email.split('@').first : p.fullName.split(' ').first,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.text)),
            const SizedBox(height: 2),
            Text((p.department ?? 'Team').toUpperCase(),
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: AppColors.textMuted)),
          ],
        ),
      );
}

/// Area/line chart of total check-ins per day (blue gradient fill).
class _AreaChart extends StatelessWidget {
  final List<DayCount> trend;
  const _AreaChart({required this.trend});

  @override
  Widget build(BuildContext context) {
    final maxY = (trend.map((d) => d.total).fold<int>(0, (a, b) => a > b ? a : b) + 2).toDouble();
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY,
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
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < trend.length; i++) FlSpot(i.toDouble(), trend[i].total.toDouble())],
            isCurved: true,
            color: AppColors.primary,
            barWidth: 4,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.primary.withValues(alpha: 0.28), AppColors.primary.withValues(alpha: 0.0)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
