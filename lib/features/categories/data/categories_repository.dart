import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/models/category.dart';

class CategoriesRepository {
  CategoriesRepository(this._client);

  final SupabaseClient _client;

  Future<List<Category>> getCategories() async {
    try {
      final data = await _client
          .from('categories')
          .select()
          .order('sort_order');
      return (data as List)
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }
}
