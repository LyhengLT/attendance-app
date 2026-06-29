import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: const Eyebrow('Settings'),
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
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
    final p = ref.read(profileProvider).valueOrNull;
    final name = TextEditingController(text: p?.fullName ?? '');
    final phone = TextEditingController(text: p?.phone ?? '');
    final position = TextEditingController(text: p?.position ?? '');
    final avatar = TextEditingController(text: p?.avatarUrl ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.lg)),
        title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
              const SizedBox(height: 10),
              TextField(controller: position, decoration: const InputDecoration(labelText: 'Position')),
              const SizedBox(height: 10),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
              const SizedBox(height: 10),
              TextField(controller: avatar, decoration: const InputDecoration(labelText: 'Avatar image URL')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
            onPressed: () async {
              await ref.read(profileControllerProvider).update(
                    fullName: name.text.trim(),
                    phone: phone.text.trim(),
                    position: position.text.trim(),
                    avatarUrl: avatar.text.trim(),
                  );
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated ✓')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
