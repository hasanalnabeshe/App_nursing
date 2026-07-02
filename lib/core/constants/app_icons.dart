import 'package:flutter/material.dart';

/// Maps a category `icon_key` (stored in the DB) to a concrete [IconData]
/// so new categories can be added from the admin panel without an app
/// release, as long as they reuse one of these keys.
class AppIcons {
  AppIcons._();

  static const Map<String, IconData> categoryIcons = {
    'anatomy': Icons.accessibility_new_rounded,
    'physiology': Icons.monitor_heart_rounded,
    'pharmacology': Icons.medication_rounded,
    'pflege': Icons.volunteer_activism_rounded,
    'clinical_practice': Icons.local_hospital_rounded,
    'exams': Icons.fact_check_rounded,
    'study': Icons.menu_book_rounded,
    'ausbildung': Icons.school_rounded,
    'life_in_germany': Icons.flag_rounded,
    'jobs': Icons.work_rounded,
    'general': Icons.forum_rounded,
  };

  static IconData forKey(String key) =>
      categoryIcons[key] ?? Icons.category_rounded;
}
