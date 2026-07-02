import 'package:email_validator/email_validator.dart';

import '../../l10n/gen/app_localizations.dart';

/// Form-field validators. All take the localized [AppLocalizations] so
/// screens can pass them straight to a [TextFormField.validator].
class Validators {
  Validators._();

  static String? email(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) return l10n.errorFieldRequired;
    if (!EmailValidator.validate(value.trim())) return l10n.errorInvalidEmail;
    return null;
  }

  static String? password(AppLocalizations l10n, String? value) {
    if (value == null || value.isEmpty) return l10n.errorFieldRequired;
    if (value.length < 8) return l10n.errorPasswordTooShort;
    return null;
  }

  static String? confirmPassword(
    AppLocalizations l10n,
    String? value,
    String password,
  ) {
    if (value == null || value.isEmpty) return l10n.errorFieldRequired;
    if (value != password) return l10n.errorPasswordsDoNotMatch;
    return null;
  }

  static String? required(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) return l10n.errorFieldRequired;
    return null;
  }
}
