import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/report.dart';
import '../../../core/providers/supabase_provider.dart';
import '../data/reports_repository.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(supabaseClientProvider));
});

final pendingReportsProvider = FutureProvider<List<Report>>((ref) {
  return ref.watch(reportsRepositoryProvider).getPendingReports();
});
