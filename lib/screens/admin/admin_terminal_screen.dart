import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../models/attendance_log.dart';
import '../../models/request.dart';
import '../../providers/admin_provider.dart';
import '../../providers/request_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/status_badge.dart';

class AdminTerminalScreen extends ConsumerWidget {
  const AdminTerminalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          leading: IconButton(onPressed: () => context.go('/admin'), icon: const Icon(Icons.arrow_back)),
          title: const Text('Admin Terminal'),
          bottom: const TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            tabs: [Tab(text: 'Approvals'), Tab(text: 'Employees'), Tab(text: 'Logs')],
          ),
        ),
        body: const SafeArea(
          top: false,
          child: TabBarView(children: [_ApprovalsTab(), _EmployeesTab(), _LogsTab()]),
        ),
      ),
    );
  }
}

/// ---------------- Approvals ----------------
class _ApprovalsTab extends ConsumerWidget {
  const _ApprovalsTab();

  Future<void> _decide(BuildContext context, WidgetRef ref, RequestModel r, String status) async {
    final note = await _askNote(context, status);
    if (note == null) return;
    try {
      await ref.read(requestControllerProvider).decide(id: r.id, status: status, adminNote: note);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request $status')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reqs = ref.watch(allRequestsProvider);
    return reqs.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (list) {
        final pending = list.where((r) => r.isPending).toList();
        final decided = list.where((r) => !r.isPending).take(20).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Eyebrow('Pending (${pending.length})'),
            const SizedBox(height: 10),
            if (pending.isEmpty)
              const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('Nothing waiting 🎉', style: TextStyle(color: AppColors.textMuted)))),
            ...pending.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassCard(
                    radius: R.lg,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          CircleAvatar(
                            radius: 18, backgroundColor: AppColors.primarySoft,
                            child: Text(_init(r.userName), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.userName ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text(r.typeLabel, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          if (r.title != null)
                            Text(r.title!, style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w700)),
                        ]),
                        if (r.details != null && r.details!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(r.details!, style: const TextStyle(fontSize: 13, color: AppColors.textSubtle)),
                        ],
                        const SizedBox(height: 14),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _decide(context, ref, r, 'rejected'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.red,
                                side: const BorderSide(color: AppColors.border),
                                minimumSize: const Size.fromHeight(44),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.sm)),
                              ),
                              child: const Text('Decline'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                              onPressed: () => _decide(context, ref, r, 'approved'),
                              child: const Text('Approve'),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                )),
            if (decided.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Eyebrow('Recent decisions'),
              const SizedBox(height: 10),
              ...decided.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      radius: R.md,
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r.userName ?? 'Unknown'} · ${r.typeLabel}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              if (r.title != null)
                                Text(r.title!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                        StatusBadge.request(r.status),
                      ]),
                    ),
                  )),
            ],
          ],
        );
      },
    );
  }
}

/// ---------------- Employees + manual override ----------------
class _EmployeesTab extends ConsumerStatefulWidget {
  const _EmployeesTab();
  @override
  ConsumerState<_EmployeesTab> createState() => _EmployeesTabState();
}

class _EmployeesTabState extends ConsumerState<_EmployeesTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(employeeStatusProvider);
    final logs = ref.watch(allAttendanceProvider).valueOrNull ?? const [];
    final ctrl = ref.read(adminAttendanceControllerProvider);

    String? openLogId(String uid) {
      final now = DateTime.now();
      for (final l in logs) {
        if (l.userId == uid && l.checkOut == null &&
            l.checkIn.year == now.year && l.checkIn.month == now.month && l.checkIn.day == now.day) {
          return l.id;
        }
      }
      return null;
    }

    final filtered = rows.where((r) => _q.isEmpty || r.profile.fullName.toLowerCase().contains(_q.toLowerCase())).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(hintText: 'Search employees…', prefixIcon: Icon(Icons.search)),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No employees', style: TextStyle(color: AppColors.textMuted)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final r = filtered[i];
                    final openId = openLogId(r.profile.id);
                    return GlassCard(
                      padding: const EdgeInsets.all(14),
                      radius: R.md,
                      child: Row(children: [
                        CircleAvatar(
                          radius: 22, backgroundColor: AppColors.primarySoft,
                          backgroundImage: (r.profile.avatarUrl?.isNotEmpty ?? false) ? NetworkImage(r.profile.avatarUrl!) : null,
                          child: (r.profile.avatarUrl?.isEmpty ?? true)
                              ? Text(r.profile.initials, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13))
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.profile.fullName.isEmpty ? r.profile.email : r.profile.fullName,
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(r.label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        if (openId == null)
                          _miniBtn('Check in', AppColors.green, () async {
                            await ctrl.manualCheckIn(r.profile.id);
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Checked in (override)')));
                          })
                        else
                          _miniBtn('Check out', AppColors.red, () async {
                            await ctrl.manualCheckOut(openId);
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Checked out (override)')));
                          }),
                      ]),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _miniBtn(String label, Color color, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(R.sm)),
          child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12)),
        ),
      );
}

/// ---------------- Attendance logs ----------------
class _LogsTab extends ConsumerStatefulWidget {
  const _LogsTab();
  @override
  ConsumerState<_LogsTab> createState() => _LogsTabState();
}

class _LogsTabState extends ConsumerState<_LogsTab> {
  String _name = '';
  String _status = 'all';

  @override
  Widget build(BuildContext context) {
    final logs = ref.watch(allAttendanceProvider);
    return logs.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (all) {
        final filtered = all.where((l) {
          final byName = _name.isEmpty || (l.userName ?? '').toLowerCase().contains(_name.toLowerCase());
          final byStatus = _status == 'all' || l.status == _status;
          return byName && byStatus;
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(children: [
                TextField(
                  onChanged: (v) => setState(() => _name = v),
                  decoration: const InputDecoration(hintText: 'Search by name…', prefixIcon: Icon(Icons.search)),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'on_time', child: Text('On time')),
                    DropdownMenuItem(value: 'late', child: Text('Late')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'all'),
                ),
              ]),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('No records', style: TextStyle(color: AppColors.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _logRow(filtered[i]),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _logRow(AttendanceLog l) {
    final inT = DateFormat('hh:mm a').format(l.checkIn);
    final outT = l.checkOut == null ? '—' : DateFormat('hh:mm a').format(l.checkOut!);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: R.md,
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.userName?.isNotEmpty == true ? l.userName! : 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('${DateFormat('d MMM').format(l.checkIn)} · ${l.isRemote ? 'Remote' : 'Office'} · in $inT · out $outT',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        StatusBadge.attendance(l.status),
      ]),
    );
  }
}

String _init(String? name) {
  if (name == null || name.trim().isEmpty) return '?';
  final p = name.trim().split(RegExp(r'\s+'));
  return (p.length == 1 ? p.first[0] : p.first[0] + p.last[0]).toUpperCase();
}

Future<String?> _askNote(BuildContext context, String status) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.lg)),
      title: Text('${status[0].toUpperCase()}${status.substring(1)} request', style: const TextStyle(fontWeight: FontWeight.w800)),
      content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Admin note (optional)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
          onPressed: () => Navigator.pop(context, ctrl.text.trim()),
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
}
