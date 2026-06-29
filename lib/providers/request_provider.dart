import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import '../models/request.dart';
import 'auth_provider.dart';

/// The current user's requests (most recent first), realtime.
final myRequestsProvider = StreamProvider<List<RequestModel>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  final client = ref.watch(supabaseProvider);

  return client
      .from(AppConstants.tRequests)
      .stream(primaryKey: ['id'])
      .eq('user_id', session.user.id)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(RequestModel.fromMap).toList());
});

class RequestController {
  RequestController(this._client);
  final SupabaseClient _client;

  Future<void> submit({
    required String type, // overtime|correction|remote|annual|sick
    String? title,
    String? details,
    DateTime? start,
    DateTime? end,
  }) async {
    await _client.from(AppConstants.tRequests).insert({
      'user_id': _client.auth.currentUser!.id,
      'type': type,
      'title': title,
      'details': details,
      'start_date': start == null ? null : _dateOnly(start),
      'end_date': end == null ? null : _dateOnly(end),
      'status': 'pending',
    });
  }

  /// Admin: approve / reject.
  Future<void> decide({required String id, required String status, String? adminNote}) async {
    await _client
        .from(AppConstants.tRequests)
        .update({'status': status, 'admin_note': adminNote}).eq('id', id);
  }

  /// True if user has an APPROVED annual/sick leave covering today.
  Future<bool> hasApprovedLeaveToday(String userId) async {
    final today = _dateOnly(DateTime.now());
    final rows = await _client
        .from(AppConstants.tRequests)
        .select('id')
        .eq('user_id', userId)
        .eq('status', 'approved')
        .inFilter('type', ['annual', 'sick'])
        .lte('start_date', today)
        .gte('end_date', today);
    return (rows as List).isNotEmpty;
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

final requestControllerProvider =
    Provider<RequestController>((ref) => RequestController(ref.watch(supabaseProvider)));
