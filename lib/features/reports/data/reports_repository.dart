import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/models/report.dart';

class ReportsRepository {
  ReportsRepository(this._client);

  final SupabaseClient _client;

  Future<void> createReport({
    required String reporterId,
    required String targetType,
    required String targetId,
    required String reason,
  }) async {
    try {
      await _client.from('reports').insert({
        'reporter_id': reporterId,
        'target_type': targetType,
        'target_id': targetId,
        'reason': reason,
      });
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<Report>> getPendingReports() async {
    try {
      final data = await _client
          .from('reports')
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false);
      return (data as List)
          .map((e) => Report.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> updateReportStatus(String reportId, String status) async {
    try {
      await _client
          .from('reports')
          .update({
            'status': status,
            'reviewed_at': DateTime.now().toIso8601String(),
            'reviewed_by': _client.auth.currentUser?.id,
          })
          .eq('id', reportId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }
}
