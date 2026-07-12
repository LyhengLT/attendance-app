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

const _filters = [
  ('all', 'All'),
  ('pending', 'Pending'),
  ('approved', 'Approved'),
  ('rejected', 'Rejected'),
];

class RequestHubScreen extends ConsumerStatefulWidget {
  const RequestHubScreen({super.key});

  @override
  ConsumerState<RequestHubScreen> createState() => _RequestHubScreenState();
}

class _RequestHubScreenState extends ConsumerState<RequestHubScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(myRequestsProvider);
    final all = requests.valueOrNull ?? const <RequestModel>[];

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
              if (all.isNotEmpty) ...[
                Row(children: [
                  _stat('Pending', all.where((r) => r.status == 'pending').length,
                      Icons.hourglass_top_rounded, AppColors.amber, AppColors.amberSoft),
                  const SizedBox(width: 12),
                  _stat('Approved', all.where((r) => r.status == 'approved').length,
                      Icons.verified_outlined, AppColors.green, AppColors.greenSoft),
                  const SizedBox(width: 12),
                  _stat('Rejected', all.where((r) => r.status == 'rejected').length,
                      Icons.cancel_outlined, AppColors.red, AppColors.redSoft),
                ]),
                const SizedBox(height: 24),
              ],
              const Eyebrow('New Request'),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.15,
                children: _types.map(_typeCard).toList(),
              ),
              const SizedBox(height: 24),
              const Eyebrow('Submitted Requests'),
              const SizedBox(height: 12),
              if (all.isNotEmpty) ...[
                _filterChips(all),
                const SizedBox(height: 14),
              ],
              requests.when(
                loading: () => const Padding(
                    padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
                error: (e, _) => Text('Error: $e'),
                data: (list) {
                  final shown =
                      _filter == 'all' ? list : list.where((r) => r.status == _filter).toList();
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(anim),
                        child: child,
                      ),
                    ),
                    child: shown.isEmpty
                        ? KeyedSubtree(key: ValueKey('empty-$_filter'), child: _empty())
                        : Column(
                            key: ValueKey(_filter),
                            children: shown
                                .map((r) =>
                                    Padding(padding: const EdgeInsets.only(bottom: 12), child: _tile(r)))
                                .toList(),
                          ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, int value, IconData icon, Color color, Color bg) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        radius: R.md,
        child: Column(
          children: [
            IconChip(icon: icon, color: color, bg: bg, size: 36),
            const SizedBox(height: 8),
            Text('$value',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 2),
            Eyebrow(label),
          ],
        ),
      ),
    );
  }

  Widget _typeCard(_Type t) {
    return _Pressable(
      onTap: () => _openSheet(context, t),
      child: GlassCard(
        radius: R.lg,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconChip(icon: t.icon, color: t.color, bg: t.bg, size: 44),
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(color: AppColors.bg, shape: BoxShape.circle),
                  child: const Icon(Icons.add_rounded, size: 16, color: AppColors.textSubtle),
                ),
              ],
            ),
            const Spacer(),
            Text(t.label, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 3),
            Eyebrow(t.desc),
          ],
        ),
      ),
    );
  }

  Widget _filterChips(List<RequestModel> all) {
    int count(String f) => f == 'all' ? all.length : all.where((r) => r.status == f).length;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: _filters.map((f) {
          final selected = _filter == f.$1;
          final c = count(f.$1);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _filter = f.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                ),
                child: Row(
                  children: [
                    Text(f.$2,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : AppColors.textSubtle)),
                    if (c > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: selected ? Colors.white.withValues(alpha: 0.25) : AppColors.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$c',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: selected ? Colors.white : AppColors.textSubtle)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _empty() {
    final label = _filter == 'all' ? 'No requests yet' : 'No $_filter requests';
    return GlassCard(
      radius: R.lg,
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: AppColors.bg, shape: BoxShape.circle),
            child: const Icon(Icons.inbox_outlined, size: 28, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 4),
          const Text('Tap a card above to submit one',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inDays >= 7) return DateFormat('MMM d').format(d);
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    if (diff.inMinutes >= 1) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  Widget _tile(RequestModel r) {
    final t = _types.firstWhere((e) => e.id == r.type, orElse: () => _types.first);
    final f = DateFormat('MMM d');
    final range = r.startDate == null
        ? null
        : '${f.format(r.startDate!)} – ${f.format(r.endDate ?? r.startDate!)}';
    final subtitle = r.title ?? range ?? DateFormat('MMM d, yyyy').format(r.createdAt);
    final note = r.adminNote?.trim();
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: R.md,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconChip(icon: t.icon, color: t.color, bg: t.bg, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.typeLabel,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.event_outlined, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                        ),
                        Text(' · ${_ago(r.createdAt)}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.request(r.status),
            ],
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(R.sm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: AppColors.textSubtle),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(note,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSubtle, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openSheet(BuildContext context, _Type t) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true, // float above the bottom nav bar
      backgroundColor: Colors.transparent,
      builder: (_) => _RequestSheet(type: t),
    );
  }
}

/// Scales down slightly while pressed — tactile feedback for tappable cards.
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _Pressable({required this.child, required this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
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
  int? _hours;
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
      String? title;
      if (t.dateRange && _start != null) {
        title = '${f.format(_start!)} - ${f.format(_end ?? _start!)}';
      } else if (t.id == 'overtime' && _hours != null) {
        title = '$_hours Hour${_hours == 1 ? '' : 's'}';
      }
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
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Row(children: [
                IconChip(icon: t.icon, color: t.color, bg: t.bg),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('New ${t.label}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
                      const SizedBox(height: 2),
                      Eyebrow(t.desc),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: AppColors.bg, shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSubtle),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              if (t.dateRange) ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(R.md),
                  ),
                  child: _calendar(),
                ),
                const SizedBox(height: 12),
                _rangeSummary(),
                const SizedBox(height: 14),
              ],
              if (t.id == 'overtime') ...[
                const Eyebrow('Duration'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final h in const [1, 2, 3, 4]) ...[
                      _hourChip(h),
                      if (h != 4) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: t.id == 'correction' ? 'Describe the entry error…' : 'Notes (optional)…',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send, size: 18),
                  label: const Text('Submit Request'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hourChip(int h) {
    final selected = _hours == h;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _hours = selected ? null : h),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.bg,
            borderRadius: BorderRadius.circular(R.sm),
          ),
          child: Text('${h}h',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textSubtle)),
        ),
      ),
    );
  }

  Widget _rangeSummary() {
    final f = DateFormat('MMM d');
    final picked = _start != null;
    final days = picked ? (_end ?? _start!).difference(_start!).inDays + 1 : 0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: picked ? AppColors.primarySoft : AppColors.bg,
        borderRadius: BorderRadius.circular(R.sm),
      ),
      child: Row(
        children: [
          Icon(Icons.event_available_outlined,
              size: 16, color: picked ? AppColors.primary : AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              picked
                  ? '${f.format(_start!)} → ${f.format(_end ?? _start!)}'
                  : 'Select your dates on the calendar',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: picked ? AppColors.primary : AppColors.textMuted),
            ),
          ),
          if (picked)
            Text('$days day${days == 1 ? '' : 's'}',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
        ],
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
