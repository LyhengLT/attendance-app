import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import 'auth_provider.dart';

/// Updates the current user's profile fields + avatar upload.
class ProfileController {
  ProfileController(this._ref);
  final Ref _ref;
  SupabaseClient get _client => _ref.read(supabaseProvider);

  Future<void> update({
    String? fullName,
    String? phone,
    String? position,
    String? avatarUrl,
    String? department,
    String? gender,
    String? dateOfBirth, // ISO yyyy-MM-dd
    String? address,
    String? bio,
    String? employmentType,
    String? workLocation,
    String? manager,
  }) async {
    final uid = _client.auth.currentUser!.id;
    final data = <String, dynamic>{};
    if (fullName != null) data['full_name'] = fullName;
    if (phone != null) data['phone'] = phone;
    if (position != null) data['position'] = position;
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    if (department != null) data['department'] = department;
    if (gender != null) data['gender'] = gender;
    if (dateOfBirth != null) data['date_of_birth'] = dateOfBirth.isEmpty ? null : dateOfBirth;
    if (address != null) data['address'] = address;
    if (bio != null) data['bio'] = bio;
    if (employmentType != null) data['employment_type'] = employmentType;
    if (workLocation != null) data['work_location'] = workLocation;
    if (manager != null) data['manager'] = manager;
    if (data.isEmpty) return;
    await _client.from(AppConstants.tProfiles).update(data).eq('id', uid);
    _ref.invalidate(profileProvider);
  }

  /// Uploads picked image bytes to the public `avatars` bucket and returns the
  /// public URL. Requires an `avatars` storage bucket (see schema_v2 SQL).
  Future<String> uploadAvatar(Uint8List bytes, {String ext = 'jpg'}) async {
    final uid = _client.auth.currentUser!.id;
    final path = '$uid/avatar.$ext';
    await _client.storage.from('avatars').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
    // Cache-bust so the new image shows immediately.
    final url = _client.storage.from('avatars').getPublicUrl(path);
    return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
  }
}

final profileControllerProvider = Provider<ProfileController>((ref) => ProfileController(ref));
