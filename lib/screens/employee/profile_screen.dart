import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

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
                    onTap: () => ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('${it.$4} — coming soon'))),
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

  void _editDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _EditProfileSheet(),
    );
  }
}

/// Modern edit-profile bottom sheet with a tap-to-change photo.
class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet();
  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _position;
  late final TextEditingController _phone;
  String? _avatarUrl;
  Uint8List? _pickedBytes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider).valueOrNull;
    _name = TextEditingController(text: p?.fullName ?? '');
    _position = TextEditingController(text: p?.position ?? '');
    _phone = TextEditingController(text: p?.phone ?? '');
    _avatarUrl = p?.avatarUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _position.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _pickedBytes = bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Photo: $e'), backgroundColor: AppColors.red));
      }
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final ctrl = ref.read(profileControllerProvider);
      String? newUrl;
      if (_pickedBytes != null) {
        newUrl = await ctrl.uploadAvatar(_pickedBytes!);
      }
      await ctrl.update(
        fullName: _name.text.trim(),
        position: _position.text.trim(),
        phone: _phone.text.trim(),
        avatarUrl: newUrl,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated ✓')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e'), backgroundColor: AppColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final hasImg = _pickedBytes != null || (_avatarUrl?.isNotEmpty ?? false);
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
                width: 44, height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const Text('Edit Profile',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 20),
            // Tappable avatar with camera badge
            Center(
              child: GestureDetector(
                onTap: _busy ? null : _pickPhoto,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 104, height: 104,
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
                      child: hasImg ? null : const Icon(Icons.person, size: 40, color: AppColors.primary),
                    ),
                    Positioned(
                      right: -2, bottom: -2,
                      child: Container(
                        width: 34, height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _busy ? null : _pickPhoto,
                child: const Text('Change Photo', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 12),
            _label('Full Name'),
            TextField(controller: _name, decoration: const InputDecoration(hintText: 'Your name')),
            const SizedBox(height: 14),
            _label('Position'),
            TextField(controller: _position, decoration: const InputDecoration(hintText: 'e.g. Developer')),
            const SizedBox(height: 14),
            _label('Phone'),
            TextField(controller: _phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'Phone number')),
            const SizedBox(height: 22),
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

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Eyebrow(t),
      );
}
