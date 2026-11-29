class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class NetworkException extends ApiException {
  const NetworkException([super.message = 'Unable to reach BioLens server.']);
}

class RequestTimeoutException extends ApiException {
  const RequestTimeoutException([
    super.message = 'Request timed out. Please retry.',
  ]);
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException([
    super.message = 'Session expired. Please sign in again.',
  ]) : super(statusCode: 401);
}

class AiAnalysisException extends ApiException {
  const AiAnalysisException([
    super.message = 'AI analysis failed to process this report.',
  ]);
}
