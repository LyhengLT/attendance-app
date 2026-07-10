import 'package:flutter/material.dart';
import '../../core/constants.dart';

const kLateReasons = [
  'Traffic Congestion',
  'Public Transport Delay',
  'Medical/Doctor Appointment',
  'Family Emergency',
  'Vehicle Breakdown',
  'Weather Conditions',
  'Overslept',
  'Other',
];

/// Bottom sheet shown when checking in after 09:00. Returns the reason, or null.
Future<String?> showLateReasonSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true, // cover the bottom nav bar
    backgroundColor: Colors.transparent,
    builder: (_) => const _LateReasonSheet(),
  );
}

class _LateReasonSheet extends StatefulWidget {
  const _LateReasonSheet();
  @override
  State<_LateReasonSheet> createState() => _LateReasonSheetState();
}

class _LateReasonSheetState extends State<_LateReasonSheet> {
  String? _selected;
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  String? get _result {
    if (_selected == null) return null;
    if (_selected == 'Other') return _custom.text.trim().isEmpty ? null : _custom.text.trim();
    return _selected;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.82,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
        child: Column(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Late Check-in',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                    SizedBox(height: 4),
                    Row(children: [
                      Icon(Icons.error_outline, size: 14, color: AppColors.amber),
                      SizedBox(width: 5),
                      Text('REQUIRED ACTION',
                          style: TextStyle(color: AppColors.amber, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                    ]),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSubtle),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFFF1F3F6)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              "You're checking in after the standard start time (09:00 AM). Please provide a reason for the delay.",
              style: TextStyle(color: AppColors.textSubtle, height: 1.5, fontSize: 13),
            ),
            const SizedBox(height: 18),
            // Scrollable reason list
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...kLateReasons.map((r) {
                    final sel = _selected == r;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: () => setState(() => _selected = r),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primarySoft : const Color(0xFFF7F8FA),
                            borderRadius: BorderRadius.circular(R.sm),
                            border: Border.all(color: sel ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
                          ),
                          child: Text(r,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel ? AppColors.primary : AppColors.textSubtle)),
                        ),
                      ),
                    );
                  }),
                  if (_selected == 'Other') ...[
                    const SizedBox(height: 4),
                    TextField(
                      controller: _custom,
                      maxLines: 3,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: 'Please specify…'),
                    ),
                  ],
                ],
              ),
            ),
            // Pinned confirm button
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _result == null ? null : () => Navigator.pop(context, _result),
                    child: const Text('Confirm Check-in'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
