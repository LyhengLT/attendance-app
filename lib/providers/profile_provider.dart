import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import 'auth_provider.dart';

/// Updates the current user's profile fields.
class ProfileController {
  ProfileController(this._ref);
  final Ref _ref;
  SupabaseClient get _client => _ref.read(supabaseProvider);

  Future<void> update({String? fullName, String? phone, String? position, String? avatarUrl}) async {
    final uid = _client.auth.currentUser!.id;
    final data = <String, dynamic>{};
    if (fullName != null) data['full_name'] = fullName;
    if (phone != null) data['phone'] = phone;
    if (position != null) data['position'] = position;
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    if (data.isEmpty) return;
    await _client.from(AppConstants.tProfiles).update(data).eq('id', uid);
    ref_invalidate();
  }

  void ref_invalidate() => _ref.invalidate(profileProvider);
}

final profileControllerProvider = Provider<ProfileController>((ref) => ProfileController(ref));
