import '../../l10n/gen/app_localizations.dart';

/// Maps a category `slug` (stored in the DB) to its localized display name.
String localizedCategoryName(AppLocalizations l10n, String slug) {
  return switch (slug) {
    'anatomy' => l10n.categoryAnatomy,
    'physiology' => l10n.categoryPhysiology,
    'pharmacology' => l10n.categoryPharmacology,
    'pflege' => l10n.categoryPflege,
    'clinical_practice' => l10n.categoryClinicalPractice,
    'exams' => l10n.categoryExams,
    'study' => l10n.categoryStudy,
    'ausbildung' => l10n.categoryAusbildung,
    'life_in_germany' => l10n.categoryLifeInGermany,
    'jobs' => l10n.categoryJobs,
    _ => l10n.categoryGeneral,
  };
}
