sealed class Failure {
  const Failure(this.message, {this.code});
  final String message;
  final String? code;
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Check your connection and try again.',
  ]);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Please sign in to continue.',
    String? code,
  ]) : super(code: code);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = 'This account is disabled.',
    String? code,
  ]) : super(code: code);
}

class ValidationFailure extends Failure {
  const ValidationFailure([
    super.message = 'Please check the details and try again.',
    String? code,
  ]) : super(code: code);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([
    super.message = 'This item is not available.',
    String? code,
  ]) : super(code: code);
}

class ConflictFailure extends Failure {
  const ConflictFailure([
    super.message = 'This action could not be completed.',
    String? code,
  ]) : super(code: code);
}

class RateLimitedFailure extends Failure {
  const RateLimitedFailure([
    super.message = 'Please wait before trying again.',
    String? code,
  ]) : super(code: code);
}

class UnknownFailure extends Failure {
  const UnknownFailure([
    super.message = 'Something went wrong. Please try again.',
    String? code,
  ]) : super(code: code);
}

/// Raised when a feature is intentionally unavailable in this build — e.g. a
/// release build without the demo flag where there is no real backend wired in
/// yet. Lets the UI show a neutral "service unavailable / not configured"
/// state instead of a working bypass.
class ServiceUnavailableFailure extends Failure {
  const ServiceUnavailableFailure([
    super.message = 'This service is not available right now.',
    String? code,
  ]) : super(code: code);
}
