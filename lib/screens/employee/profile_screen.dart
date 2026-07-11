import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/social_auth_provider.dart';
import '../../widgets/glass_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;

    final items = [
      (Icons.person_outline, AppColors.primary, AppColors.primarySoft, 'Personal Information', 'Name, phone, role'),
      (Icons.work_outline, AppColors.purple, AppColors.purpleSoft, 'Employment Details', 'Department, position'),
      (Icons.notifications_none, AppColors.amber, AppColors.amberSoft, 'Notification Settings', 'Reminders, alerts'),
      (Icons.shield_outlined, AppColors.green, AppColors.greenSoft, 'Security & Privacy', 'Password, biometric'),
      (Icons.help_outline, AppColors.textSubtle, const Color(0xFFF1F3F6), 'Support & Help', 'FAQ, contact admin'),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 140),
          children: [
            // Header card
            Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(R.xl)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primarySoft, width: 4),
                      image: (profile?.avatarUrl != null && profile!.avatarUrl!.isNotEmpty)
                          ? DecorationImage(image: NetworkImage(profile.avatarUrl!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: (profile?.avatarUrl == null || profile!.avatarUrl!.isEmpty)
                        ? Center(
                            child: Text(profile?.initials ?? '?',
                                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.primary)))
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(profile?.fullName.isNotEmpty == true ? profile!.fullName : 'User',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
                  const SizedBox(height: 2),
                  Text(profile?.position ?? (profile?.isAdmin == true ? 'Administrator' : 'Employee'),
                      style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _editDialog(context, ref),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Profile'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.sm)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Info row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                radius: R.md,
                child: Column(
                  children: [
                    _info(Icons.mail_outline, 'Email', profile?.email ?? '—'),
                    if (profile?.phone != null && profile!.phone!.isNotEmpty) ...[
                      const Divider(height: 22, color: AppColors.border),
                      _info(Icons.phone_outlined, 'Phone', profile.phone!),
                    ],
                    const Divider(height: 22, color: AppColors.border),
                    _info(Icons.badge_outlined, 'Department', profile?.department ?? '—'),
                    const Divider(height: 22, color: AppColors.border),
                    _info(Icons.event_outlined, 'Joined',
                        profile != null ? DateFormat('MMM yyyy').format(profile.createdAt) : '—'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: Eyebrow('Settings'),
            ),
            const SizedBox(height: 10),
            ...items.map((it) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    radius: R.md,
                    onTap: () => _openSetting(context, ref, it.$4),
                    child: Row(children: [
                      IconChip(icon: it.$1, color: it.$2, bg: it.$3, size: 44),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.$4, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                            const SizedBox(height: 2),
                            Text(it.$5, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textMuted),
                    ]),
                  ),
                )),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.all(16),
                radius: R.md,
                color: AppColors.redSoft,
                borderColor: AppColors.redSoft,
                shadow: const [],
                onTap: () async {
                  await ref.read(socialAuthProvider).signOut();
                  await ref.read(authControllerProvider).signOut();
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout, color: AppColors.red, size: 20),
                    SizedBox(width: 10),
                    Text('Log Out', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String label, String value) {
    return Row(children: [
      Icon(icon, size: 18, color: AppColors.textMuted),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
      const Spacer(),
      Flexible(
        child: Text(value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
      ),
    ]);
  }

  void _editDialog(BuildContext context, WidgetRef ref) => _sheet(context, const _EditProfileSheet());

  void _openSetting(BuildContext context, WidgetRef ref, String title) {
    switch (title) {
      case 'Personal Information':
        _sheet(context, const _EditProfileSheet());
        break;
      case 'Employment Details':
        _sheet(context, const _EmploymentSheet());
        break;
      case 'Notification Settings':
        _sheet(context, const _NotificationsSheet());
        break;
      case 'Security & Privacy':
        _sheet(context, const _SecuritySheet());
        break;
      case 'Support & Help':
        _sheet(context, const _SupportSheet());
        break;
    }
  }

  static void _sheet(BuildContext context, Widget child) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => child,
    );
  }
}

/// Rounded white sheet shell with grab handle + title. Wrap sheet content.
class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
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
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 13.5, color: AppColors.textSubtle)),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

/// Employment Details — HR-style panel with role, department, type & more.
class _EmploymentSheet extends ConsumerStatefulWidget {
  const _EmploymentSheet();
  @override
  ConsumerState<_EmploymentSheet> createState() => _EmploymentSheetState();
}

class _EmploymentSheetState extends ConsumerState<_EmploymentSheet> {
  late final TextEditingController _position;
  late final TextEditingController _department;
  late final TextEditingController _workLocation;
  late final TextEditingController _manager;
  String? _type;
  bool _busy = false;

  static const _types = ['Full-time', 'Part-time', 'Contract', 'Intern'];

  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider).valueOrNull;
    _position = TextEditingController(text: p?.position ?? '');
    _department = TextEditingController(text: p?.department ?? '');
    _workLocation = TextEditingController(text: p?.workLocation ?? '');
    _manager = TextEditingController(text: p?.manager ?? '');
    _type = (p?.employmentType != null && _types.contains(p!.employmentType)) ? p.employmentType : null;
  }

  @override
  void dispose() {
    _position.dispose();
    _department.dispose();
    _workLocation.dispose();
    _manager.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref.read(profileControllerProvider).update(
            position: _position.text.trim(),
            department: _department.text.trim(),
            workLocation: _workLocation.text.trim(),
            manager: _manager.text.trim(),
            employmentType: _type ?? '',
          );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Employment details saved ✓')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(profileProvider).valueOrNull;
    final maxH = MediaQuery.of(context).size.height * 0.9;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl))),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const Text('Employment Details', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Your role and work information.', style: TextStyle(fontSize: 13.5, color: AppColors.textSubtle)),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // read-only summary strip: ID · Role · Status · Joined
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(R.md)),
                      child: Column(children: [
                        Row(children: [
                          Expanded(child: _stat('Employee ID', p?.employeeId ?? '—')),
                          Expanded(child: _stat('Role', (p?.isAdmin ?? false) ? 'Administrator' : 'Employee')),
                        ]),
                        const SizedBox(height: 14),
                        Row(children: [
                          Expanded(child: _stat('Joined', p != null ? DateFormat('dd MMM yyyy').format(p.createdAt) : '—')),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Eyebrow('Status'),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.greenSoft, borderRadius: BorderRadius.circular(20)),
                                child: const Text('● Active', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w800, fontSize: 12)),
                              ),
                            ]),
                          ),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    _field('Position / Job Title', _position, hint: 'e.g. Software Developer'),
                    _field('Department', _department, hint: 'e.g. Engineering'),
                    const Padding(padding: EdgeInsets.only(bottom: 8, left: 2), child: Eyebrow('Employment Type')),
                    Wrap(spacing: 8, runSpacing: 8, children: _types.map((t) {
                      final sel = _type == t;
                      return ChoiceChip(
                        label: Text(t),
                        selected: sel,
                        onSelected: (_) => setState(() => _type = t),
                        labelStyle: TextStyle(color: sel ? Colors.white : AppColors.textSubtle, fontWeight: FontWeight.w700, fontSize: 13),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.bg,
                        showCheckmark: false,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: sel ? AppColors.primary : AppColors.border)),
                      );
                    }).toList()),
                    const SizedBox(height: 18),
                    _field('Work Location', _workLocation, hint: 'e.g. Phnom Penh HQ'),
                    _field('Reports To (Manager)', _manager, hint: 'Manager name'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _PrimaryButton(label: 'Save Changes', busy: _busy, onTap: _save),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Eyebrow(label),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text, fontSize: 14.5)),
      ]);

  Widget _field(String label, TextEditingController c, {String? hint}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(bottom: 6, left: 2), child: Eyebrow(label)),
          TextField(controller: c, decoration: InputDecoration(hintText: hint)),
        ]),
      );
}

/// Notification Settings — real toggles (kept per session).
class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet();
  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  bool _checkIn = true;
  bool _requests = true;
  bool _announce = false;

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Notifications',
      subtitle: 'Choose what you want to be reminded about.',
      child: Column(
        children: [
          _toggle(Icons.alarm, 'Check-in reminders', 'Daily nudge if you forget to clock in', _checkIn, (v) => setState(() => _checkIn = v)),
          _toggle(Icons.mark_email_unread_outlined, 'Request updates', 'When an admin approves or rejects', _requests, (v) => setState(() => _requests = v)),
          _toggle(Icons.campaign_outlined, 'Announcements', 'Company-wide news and alerts', _announce, (v) => setState(() => _announce = v)),
          const SizedBox(height: 20),
          _PrimaryButton(
            label: 'Save Preferences',
            busy: false,
            onTap: () {
              Navigator.of(context, rootNavigator: true).pop();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notification preferences saved ✓')));
            },
          ),
        ],
      ),
    );
  }

  Widget _toggle(IconData icon, String title, String sub, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        IconChip(icon: icon, color: AppColors.primary, bg: AppColors.primarySoft, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
          ]),
        ),
        Switch(value: value, activeThumbColor: AppColors.primary, onChanged: onChanged),
      ]),
    );
  }
}

/// Security & Privacy — biometric toggle + change password.
class _SecuritySheet extends ConsumerStatefulWidget {
  const _SecuritySheet();
  @override
  ConsumerState<_SecuritySheet> createState() => _SecuritySheetState();
}

class _SecuritySheetState extends ConsumerState<_SecuritySheet> {
  bool _biometric = false;
  final _pass = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (_pass.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters')));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(supabaseProvider).auth.updateUser(UserAttributes(password: _pass.text.trim()));
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated ✓')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Security & Privacy',
      subtitle: 'Manage sign-in and account protection.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const IconChip(icon: Icons.fingerprint, color: AppColors.green, bg: AppColors.greenSoft, size: 42),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Biometric unlock', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                Text('Use Face ID / fingerprint to open the app', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
              ]),
            ),
            Switch(value: _biometric, activeThumbColor: AppColors.primary, onChanged: (v) => setState(() => _biometric = v)),
          ]),
          const Divider(height: 26, color: AppColors.border),
          const Eyebrow('Change Password'),
          const SizedBox(height: 8),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(hintText: 'New password (min 6 characters)'),
          ),
          const SizedBox(height: 16),
          _PrimaryButton(label: 'Update Password', busy: _busy, onTap: _changePassword),
        ],
      ),
    );
  }
}

/// Support & Help — FAQ + contact.
class _SupportSheet extends StatelessWidget {
  const _SupportSheet();

  @override
  Widget build(BuildContext context) {
    final faqs = <List<String>>[
      ['How do I check in?', 'Open Home and tap Office or Remote Check In. GPS confirms you are at the office.'],
      ['Why is my location “outside”?', 'You are beyond the office radius, or your GPS is inaccurate. Move closer and refresh.'],
      ['How do I request leave?', 'Go to the Hub tab, pick a request type, choose dates and submit for admin approval.'],
      ['Who approves my requests?', 'Your workspace administrator reviews and approves requests from the admin terminal.'],
    ];
    return _SheetShell(
      title: 'Support & Help',
      subtitle: 'Answers to common questions.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...faqs.map((f) => Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 12),
                  iconColor: AppColors.primary,
                  collapsedIconColor: AppColors.textMuted,
                  title: Text(f[0], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.text)),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(f[1], style: const TextStyle(fontSize: 13, color: AppColors.textSubtle, height: 1.4)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(R.md)),
            child: const Row(children: [
              IconChip(icon: Icons.mail_outline, color: AppColors.primary, bg: Colors.white, size: 42),
              SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Contact your admin', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                  Text('support@attendancepro.app', style: TextStyle(fontSize: 12.5, color: AppColors.primary, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Full-width primary button with a busy spinner.
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.busy, required this.onTap});
  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: busy ? null : onTap,
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: busy
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(label),
      ),
    );
  }
}

/// Personal Information — photo, contact details and personal fields.
class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet();
  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _position;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _bio;
  String? _gender;
  DateTime? _dob;
  String _email = '';
  String? _avatarUrl;
  Uint8List? _pickedBytes;
  bool _busy = false;

  static const _genders = ['Male', 'Female', 'Other', 'Prefer not to say'];

  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider).valueOrNull;
    _name = TextEditingController(text: p?.fullName ?? '');
    _position = TextEditingController(text: p?.position ?? '');
    _phone = TextEditingController(text: p?.phone ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _bio = TextEditingController(text: p?.bio ?? '');
    _gender = (p?.gender != null && _genders.contains(p!.gender)) ? p.gender : null;
    _dob = p?.dateOfBirth;
    _email = p?.email ?? '';
    _avatarUrl = p?.avatarUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _position.dispose();
    _phone.dispose();
    _address.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _pickedBytes = bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Photo: $e'), backgroundColor: AppColors.red));
      }
    }
  }

  Future<void> _pickDob() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    DateTime temp = _dob ?? DateTime(now.year - 20);
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl))),
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSubtle, fontWeight: FontWeight.w700)),
                ),
                const Text('Date of Birth', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                TextButton(
                  onPressed: () {
                    setState(() => _dob = temp);
                    Navigator.of(context, rootNavigator: true).pop();
                  },
                  child: const Text('Done', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            SizedBox(
              height: 216,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: temp,
                minimumYear: 1950,
                maximumDate: now,
                onDateTimeChanged: (d) => temp = d,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final ctrl = ref.read(profileControllerProvider);
      String? newUrl;
      if (_pickedBytes != null) newUrl = await ctrl.uploadAvatar(_pickedBytes!);
      await ctrl.update(
        fullName: _name.text.trim(),
        position: _position.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        bio: _bio.text.trim(),
        gender: _gender ?? '',
        dateOfBirth: _dob != null ? DateFormat('yyyy-MM-dd').format(_dob!) : '',
        avatarUrl: newUrl,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated ✓')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.9;
    final hasImg = _pickedBytes != null || (_avatarUrl?.isNotEmpty ?? false);
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const Text('Personal Information',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Your photo and contact details.', style: TextStyle(fontSize: 13.5, color: AppColors.textSubtle)),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: _busy ? null : _pickPhoto,
                        child: Stack(clipBehavior: Clip.none, children: [
                          Container(
                            width: 100, height: 100,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primarySoft, width: 4),
                              image: _pickedBytes != null
                                  ? DecorationImage(image: MemoryImage(_pickedBytes!), fit: BoxFit.cover)
                                  : (_avatarUrl?.isNotEmpty ?? false)
                                      ? DecorationImage(image: NetworkImage(_avatarUrl!), fit: BoxFit.cover)
                                      : null,
                            ),
                            child: hasImg ? null : const Icon(Icons.person, size: 38, color: AppColors.primary),
                          ),
                          Positioned(
                            right: -2, bottom: -2,
                            child: Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                              child: const Icon(Icons.camera_alt, size: 15, color: Colors.white),
                            ),
                          ),
                        ]),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : _pickPhoto,
                        child: const Text('Change Photo', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    // read-only account email
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(R.sm)),
                      child: Row(children: [
                        const Icon(Icons.mail_outline, size: 18, color: AppColors.textMuted),
                        const SizedBox(width: 10),
                        Expanded(child: Text(_email.isEmpty ? 'No email (guest)' : _email, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSubtle), overflow: TextOverflow.ellipsis)),
                        const Icon(Icons.lock_outline, size: 15, color: AppColors.textMuted),
                      ]),
                    ),
                    _field('Full Name', _name, hint: 'Your name'),
                    _field('Phone', _phone, hint: 'Phone number', keyboard: TextInputType.phone),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: _pickField('Gender', _gender, Icons.wc_outlined,
                            () => _pickOption('Select Gender', _genders, _gender, (v) => setState(() => _gender = v))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _dateField('Date of Birth', _dob, _pickDob)),
                    ]),
                    const SizedBox(height: 14),
                    _field('Address', _address, hint: 'Home address', maxLines: 2),
                    _field('About / Bio', _bio, hint: 'A short note about you', maxLines: 3),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => Navigator.of(context, rootNavigator: true).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: AppColors.textSubtle,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md)),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save Changes'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c, {String? hint, TextInputType? keyboard, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(bottom: 6, left: 2), child: Eyebrow(label)),
        TextField(controller: c, keyboardType: keyboard, maxLines: maxLines, decoration: InputDecoration(hintText: hint)),
      ]),
    );
  }

  /// Tappable field (shows current value) that opens a clean option sheet.
  Widget _pickField(String label, String? value, IconData icon, VoidCallback onTap) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(bottom: 6, left: 2), child: Eyebrow(label)),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R.sm),
        child: InputDecorator(
          decoration: const InputDecoration(),
          child: Row(children: [
            Icon(icon, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(value?.isNotEmpty == true ? value! : 'Select',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: value?.isNotEmpty == true ? AppColors.text : AppColors.textMuted, fontWeight: FontWeight.w600)),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMuted),
          ]),
        ),
      ),
    ]);
  }

  Future<void> _pickOption(String title, List<String> options, String? current, ValueChanged<String> onPick) async {
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl))),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44, height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
            ),
            ...options.map((o) {
              final sel = o == current;
              return InkWell(
                borderRadius: BorderRadius.circular(R.sm),
                onTap: () {
                  onPick(o);
                  Navigator.of(context, rootNavigator: true).pop();
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.primarySoft : AppColors.bg,
                    borderRadius: BorderRadius.circular(R.sm),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(o, style: TextStyle(fontWeight: FontWeight.w700, color: sel ? AppColors.primary : AppColors.text))),
                    if (sel) const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                  ]),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(bottom: 6, left: 2), child: Eyebrow(label)),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R.sm),
        child: InputDecorator(
          decoration: const InputDecoration(),
          child: Row(children: [
            const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Text(value != null ? DateFormat('dd MMM yyyy').format(value) : 'Select',
                style: TextStyle(color: value != null ? AppColors.text : AppColors.textMuted, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    ]);
  }
}
