import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/constants.dart';
import '../../models/request.dart';
import '../../providers/request_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/status_badge.dart';

class _Type {
  final String id, label, desc;
  final IconData icon;
  final Color color, bg;
  final bool dateRange;
  const _Type(this.id, this.label, this.desc, this.icon, this.color, this.bg, this.dateRange);
}

const _types = [
  _Type('overtime', 'Overtime', 'Request extra hours', Icons.timer_outlined, AppColors.amber, AppColors.amberSoft, false),
  _Type('correction', 'Correction', 'Fix entry error', Icons.edit_outlined, AppColors.primary, AppColors.primarySoft, false),
  _Type('remote', 'Work Remote', 'Log work from home', Icons.place_outlined, AppColors.indigo, AppColors.indigoSoft, true),
  _Type('annual', 'Annual Leave', 'Holiday & vacation', Icons.calendar_month_outlined, AppColors.rose, AppColors.roseSoft, true),
  _Type('sick', 'Sick Leave', 'Medical absence', Icons.medical_services_outlined, AppColors.emerald, AppColors.emeraldSoft, true),
];

class RequestHubScreen extends ConsumerWidget {
  const RequestHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(myRequestsProvider);

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Request Hub',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text)),
                      SizedBox(height: 2),
                      Eyebrow('Manage your permissions'),
                    ],
                  ),
                  IconChip(icon: Icons.info_outline, color: AppColors.primary, bg: AppColors.primarySoft),
                ],
              ),
              const SizedBox(height: 20),
              // Type grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.15,
                children: _types
                    .map((t) => GestureDetector(
                          onTap: () => _openSheet(context, ref, t),
                          child: GlassCard(
                            radius: R.lg,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconChip(icon: t.icon, color: t.color, bg: t.bg),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.label,
                                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                                    const SizedBox(height: 3),
                                    Eyebrow(t.desc),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 24),
              const Eyebrow('Submitted Requests'),
              const SizedBox(height: 12),
              requests.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (list) => list.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: Text('No requests yet', style: TextStyle(color: AppColors.textMuted))))
                    : Column(
                        children: list
                            .map((r) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _tile(r)))
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(RequestModel r) {
    final t = _types.firstWhere((e) => e.id == r.type, orElse: () => _types.first);
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: R.md,
      child: Row(
        children: [
          IconChip(icon: t.icon, color: t.color, bg: t.bg),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.typeLabel, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                const SizedBox(height: 2),
                Text(r.title ?? DateFormat('MMM d, yyyy').format(r.createdAt),
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          StatusBadge.request(r.status),
        ],
      ),
    );
  }

  void _openSheet(BuildContext context, WidgetRef ref, _Type t) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true, // float above the bottom nav bar
      backgroundColor: Colors.transparent,
      builder: (_) => _RequestSheet(type: t),
    );
  }
}

class _RequestSheet extends ConsumerStatefulWidget {
  final _Type type;
  const _RequestSheet({required this.type});
  @override
  ConsumerState<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends ConsumerState<_RequestSheet> {
  final _notes = TextEditingController();
  DateTime? _start, _end;
  DateTime _focused = DateTime.now();
  bool _busy = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = widget.type;
    if (t.dateRange && _start == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pick a date range'), backgroundColor: AppColors.red));
      return;
    }
    setState(() => _busy = true);
    try {
      final f = DateFormat('MMM d');
      final title = t.dateRange
          ? '${f.format(_start!)} - ${f.format(_end ?? _start!)}'
          : null;
      await ref.read(requestControllerProvider).submit(
            type: t.id,
            title: title,
            details: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
            start: _start,
            end: _end ?? _start,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${t.label} request submitted ✓'), backgroundColor: AppColors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.type;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        decoration: const BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl))),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44, height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Row(children: [
                IconChip(icon: t.icon, color: t.color, bg: t.bg),
                const SizedBox(width: 12),
                Text('New ${t.label}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
              ]),
              const SizedBox(height: 18),
              if (t.dateRange) ...[
                _calendar(),
                const SizedBox(height: 8),
                Text(
                  _start == null
                      ? 'Select your dates'
                      : 'Selected: ${DateFormat('MMM d').format(_start!)} → ${DateFormat('MMM d').format(_end ?? _start!)}',
                  style: TextStyle(
                      color: _start == null ? AppColors.textMuted : AppColors.primary, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: t.id == 'correction' ? 'Describe the entry error…' : 'Notes (optional)…',
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 18),
                label: const Text('Submit Request'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calendar() {
    return TableCalendar(
      firstDay: DateTime.now().subtract(const Duration(days: 1)),
      lastDay: DateTime.now().add(const Duration(days: 365)),
      focusedDay: _focused,
      rangeStartDay: _start,
      rangeEndDay: _end,
      rangeSelectionMode: RangeSelectionMode.enforced,
      calendarFormat: CalendarFormat.month,
      availableGestures: AvailableGestures.horizontalSwipe,
      headerStyle: const HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextStyle: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      calendarStyle: CalendarStyle(
        defaultTextStyle: const TextStyle(color: AppColors.text),
        weekendTextStyle: const TextStyle(color: AppColors.textSubtle),
        todayDecoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.3), shape: BoxShape.circle),
        rangeStartDecoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        rangeEndDecoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        withinRangeDecoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
        rangeHighlightColor: AppColors.primarySoft,
      ),
      onRangeSelected: (s, e, f) => setState(() {
        _start = s;
        _end = e;
        _focused = f;
      }),
    );
  }
}
