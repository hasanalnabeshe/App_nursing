import 'package:supabase_flutter/supabase_flutter.dart';

import 'failures.dart';

/// Maps low-level Supabase/Postgrest exceptions into a domain [Failure]
/// so repositories never leak client-library types to the UI layer.
Failure mapExceptionToFailure(Object error) {
  if (error is AuthException) {
    return AuthFailure(error.message, code: error.statusCode);
  }
  if (error is PostgrestException) {
    if (error.code == '42501' || error.code == 'PGRST301') {
      return PermissionFailure(error.message, code: error.code);
    }
    return ServerFailure(error.message, code: error.code);
  }
  if (error is StorageException) {
    return ServerFailure(error.message, code: error.statusCode);
  }
  return ServerFailure(error.toString());
}
