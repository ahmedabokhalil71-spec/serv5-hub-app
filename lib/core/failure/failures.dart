import 'package:dio/dio.dart';

abstract class Failure {
  const Failure(
    this.errorMessage, {
    this.errorCode,
    this.fieldErrors = const {},
    this.details = const {},
  });

  final String errorMessage;
  final String? errorCode;
  final Map<String, List<String>> fieldErrors;
  final Map<String, dynamic> details;

  int? get statusCode => null;

  int? get remainingSeconds {
    final dynamic raw =
        details['remaining_seconds'] ?? fieldErrors['remaining_seconds']?.first;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return raw is String ? int.tryParse(raw.trim()) : null;
  }

  String? get checkoutEligibleAt {
    final dynamic raw =
        details['checkout_eligible_at'] ??
        fieldErrors['checkout_eligible_at']?.first;
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  bool get isCancelled =>
      this is RequestCancelledFailure || errorCode == 'request_cancelled';
}

bool isRequestCancelledError(Object error) {
  if (error is Failure) {
    return error.isCancelled;
  }
  if (error is DioException) {
    return error.type == DioExceptionType.cancel || CancelToken.isCancel(error);
  }
  return false;
}

class ServerFailure extends Failure {
  const ServerFailure(
    super.errorMessage, {
    this.statusCode,
    super.errorCode,
    super.fieldErrors = const {},
    super.details = const {},
  });

  @override
  final int? statusCode;

  factory ServerFailure.fromDioException(DioException exception) {
    if (exception.type == DioExceptionType.cancel ||
        CancelToken.isCancel(exception)) {
      return const RequestCancelledFailure();
    }

    if (exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.sendTimeout ||
        exception.type == DioExceptionType.receiveTimeout) {
      return const ServerFailure(
        'Request timed out. Please try again.',
        errorCode: 'timeout_error',
      );
    }

    if (exception.type == DioExceptionType.connectionError) {
      return const ServerFailure(
        'No Internet Connection',
        errorCode: 'network_error',
      );
    }

    final int? statusCode = exception.response?.statusCode;
    final dynamic responseData = exception.response?.data;

    if (responseData is Map<String, dynamic>) {
      String? extractedMessage;
      String? extractedCode;
      final Map<String, List<String>> extractedFieldErrors = {};
      final Map<String, dynamic> extractedDetails = {};

      final dynamic errorObj = responseData['error'];
      if (errorObj is Map<String, dynamic>) {
        final dynamic code = errorObj['code'];
        if (code is String && code.trim().isNotEmpty) {
          extractedCode = code.trim();
        }

        final dynamic details = errorObj['details'];
        if (details is Map) {
          details.forEach((key, value) {
            final String normalizedKey = key.toString();
            extractedDetails[normalizedKey] = value;
            if (value is List) {
              final messages = value
                  .whereType<String>()
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
              if (messages.isNotEmpty) {
                extractedFieldErrors[normalizedKey] = messages;
              }
            } else if (value is String && value.trim().isNotEmpty) {
              extractedFieldErrors[normalizedKey] = [value.trim()];
            } else if (value is num) {
              extractedFieldErrors[normalizedKey] = [value.toString()];
            }
          });
        }

        final dynamic errMessage = errorObj['message'];
        if (errMessage is String && errMessage.trim().isNotEmpty) {
          extractedMessage = errMessage.trim();
        }
      }

      if (extractedMessage == null || extractedMessage.isEmpty) {
        final dynamic topMessage = responseData['message'];
        if (topMessage is String && topMessage.trim().isNotEmpty) {
          extractedMessage = topMessage.trim();
        }
      }

      if (responseData['errors'] is Map) {
        final Map errorsMap = responseData['errors'] as Map;
        errorsMap.forEach((key, value) {
          if (value is List) {
            final messages = value
                .whereType<String>()
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
            if (messages.isNotEmpty) {
              extractedFieldErrors[key.toString()] = messages;
            }
          }
        });
      }

      if ((extractedMessage == null || extractedMessage.isEmpty) &&
          extractedFieldErrors.isNotEmpty) {
        final firstFieldMessages = extractedFieldErrors.values.first;
        if (firstFieldMessages.isNotEmpty) {
          extractedMessage = firstFieldMessages.first;
        }
      }

      if (extractedMessage != null && extractedMessage.isNotEmpty) {
        if (statusCode == 401) {
          return UnauthorizedFailure(
            extractedMessage,
            statusCode: 401,
            errorCode: extractedCode,
            fieldErrors: extractedFieldErrors,
            details: extractedDetails,
          );
        }
        return ServerFailure(
          extractedMessage,
          statusCode: statusCode,
          errorCode: extractedCode,
          fieldErrors: extractedFieldErrors,
          details: extractedDetails,
        );
      }
    }

    if (statusCode == 401) {
      return const UnauthorizedFailure('Unauthorized', statusCode: 401);
    }

    if (statusCode != null && statusCode >= 500) {
      return ServerFailure(
        'Server is temporarily unavailable. Please try again.',
        statusCode: statusCode,
      );
    }

    if (statusCode == 404) {
      return const ServerFailure(
        'Requested resource was not found.',
        statusCode: 404,
      );
    }

    final String? rawMessage = exception.message?.trim();
    final bool isDioBoilerplate =
        rawMessage == null ||
        rawMessage.isEmpty ||
        rawMessage.startsWith('This exception was thrown because');

    return ServerFailure(
      isDioBoilerplate ? 'Network request failed' : rawMessage,
      statusCode: statusCode,
    );
  }
}

class UnauthorizedFailure extends ServerFailure {
  const UnauthorizedFailure(
    super.errorMessage, {
    super.statusCode = 401,
    super.errorCode,
    super.fieldErrors = const {},
    super.details = const {},
  });
}

class RequestCancelledFailure extends ServerFailure {
  const RequestCancelledFailure([super.errorMessage = 'Request was cancelled'])
    : super(errorCode: 'request_cancelled');
}

class LocalFailure extends Failure {
  const LocalFailure(super.errorMessage);
}

class OfflineFailure extends Failure {
  const OfflineFailure([super.errorMessage = 'No Internet Connection']);
}

class ServerException implements Exception {
  final String message;
  final int? statusCode;
  const ServerException([this.message = 'Server Error', this.statusCode]);

  @override
  String toString() => message;
}

class UnauthorizedException extends ServerException {
  const UnauthorizedException([String message = 'Unauthorized'])
    : super(message, 401);
}

class OfflineException implements Exception {
  final String message;
  const OfflineException([this.message = 'No Internet Connection']);

  @override
  String toString() => message;
}
