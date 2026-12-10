import '../constants/app_strings.dart';
import '../network/firebase_client_exception.dart';
import 'app_failure.dart';

/// Turns any thrown object into a message safe for a snackbar.
String getErrorMessage(Object error) {
  if (error is FirebaseClientException) return error.message;
  if (error is AppFailure) return error.message;
  return AppStrings.errGeneric;
}
