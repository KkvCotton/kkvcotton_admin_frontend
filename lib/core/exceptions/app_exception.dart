class AppException implements Exception {
  final String message;
  final String? errorCode;
  final List<String>? details;

  AppException(this.message, {this.errorCode, this.details});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException([super.message = 'Unable to connect to KKV Cotton server. Please check your network connection.'])
      : super(errorCode: 'NETWORK_ERROR');
}

class UnauthorizedException extends AppException {
  UnauthorizedException([super.message = 'Session has expired or credentials are invalid. Please log in again.'])
      : super(errorCode: 'UNAUTHORIZED');
}

class ForbiddenException extends AppException {
  ForbiddenException([super.message = 'You do not have administrative privileges to perform this action.'])
      : super(errorCode: 'FORBIDDEN');
}

class NotFoundException extends AppException {
  NotFoundException([super.message = 'Requested resource was not found.'])
      : super(errorCode: 'RESOURCE_NOT_FOUND');
}

class ValidationException extends AppException {
  ValidationException(super.message, {List<String>? errors})
      : super(errorCode: 'VALIDATION_FAILED', details: errors);
}

class ConflictException extends AppException {
  ConflictException(super.message)
      : super(errorCode: 'CONFLICT_ERROR');
}

class ServerException extends AppException {
  ServerException([super.message = 'Backend server encountered an unexpected error.'])
      : super(errorCode: 'INTERNAL_SERVER_ERROR');
}

class EndpointNotImplementedException extends AppException {
  final String endpoint;

  EndpointNotImplementedException(this.endpoint, [String? customMessage])
      : super(
          customMessage ?? 'Backend endpoint "$endpoint" is not yet deployed on the Spring Boot server.',
          errorCode: 'ENDPOINT_NOT_IMPLEMENTED',
        );
}
