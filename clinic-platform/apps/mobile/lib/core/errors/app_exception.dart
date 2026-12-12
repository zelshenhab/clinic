import 'app_diagnostics.dart';

enum FailureKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  validation,
  server,
  notFound,
  bookingConflict,
  policyCutoff,
  slotsAvailable,
  familyLimit,
  invalidResponse,
  cancelled,
  otpExpired,
  otpInvalid,
  rateLimited,
  configuration,
  storage,
  unknown,
}

class AppException implements Exception {
  const AppException(this.kind);
  final FailureKind kind;

  /// Any error reaching the UI becomes an [AppException], so screens always
  /// show a friendly message and a retry instead of hanging or crashing.
  /// Unexpected errors are still reported (without personal data).
  factory AppException.from(Object error) {
    if (error is AppException) return error;
    AppDiagnostics.report('unexpected_error', error);
    return const AppException(FailureKind.unknown);
  }
}
