import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';

void main() {
  test('ServerFailure reads error.details.remaining_seconds and preserves message', () {
    final RequestOptions options = RequestOptions(path: 'attendance/check-out');
    final DioException exception = DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 422,
        data: <String, dynamic>{
          'success': false,
          'message': 'لا يمكنك تسجيل الانصراف قبل استكمال 5 ساعات عمل أو موافقة السوبر أدمن.',
          'error': <String, dynamic>{
            'code': 'MINIMUM_WORK_DURATION_NOT_COMPLETED',
            'details': <String, dynamic>{
              'checkout_reason': 'minimum_work_duration_not_completed',
              'checkout_eligible_at': '2026-11-18T14:07:00+02:00',
              'remaining_seconds': 5400,
            },
          },
        },
      ),
    );

    final ServerFailure failure = ServerFailure.fromDioException(exception);

    expect(failure.statusCode, 422);
    expect(failure.errorCode, 'MINIMUM_WORK_DURATION_NOT_COMPLETED');
    expect(
      failure.errorMessage,
      'لا يمكنك تسجيل الانصراف قبل استكمال 5 ساعات عمل أو موافقة السوبر أدمن.',
    );
    expect(failure.remainingSeconds, 5400);
    expect(failure.checkoutEligibleAt, '2026-11-18T14:07:00+02:00');
    expect(failure.details['remaining_seconds'], 5400);
  });

  test(
    'ServerFailure falls back to field validation error when message is absent',
    () {
      final RequestOptions options = RequestOptions(path: 'auth/login');
      final DioException exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 422,
          data: <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': 'validation_error',
              'details': <String, dynamic>{
                'identifier': <String>['Identifier is required'],
              },
            },
          },
        ),
      );

      final ServerFailure failure = ServerFailure.fromDioException(exception);
      expect(failure.errorMessage, 'Identifier is required');
      expect(failure.fieldErrors['identifier'], <String>[
        'Identifier is required',
      ]);
    },
  );

  test('ServerFailure distinguishes timeouts from offline errors and sanitizes non-JSON 502 responses', () {
    final RequestOptions options = RequestOptions(path: 'attendance/today');
    final ServerFailure timeout = ServerFailure.fromDioException(
      DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      ),
    );
    expect(timeout.errorCode, 'timeout_error');
    expect(timeout.errorMessage, 'Request timed out. Please try again.');

    final ServerFailure offline = ServerFailure.fromDioException(
      DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
    expect(offline.errorCode, 'network_error');
    expect(offline.errorMessage, 'No Internet Connection');

    final ServerFailure gatewayError = ServerFailure.fromDioException(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        message: 'This exception was thrown because the response has a status code of 502',
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 502,
          data: '<html>Bad Gateway</html>',
        ),
      ),
    );
    expect(gatewayError.statusCode, 502);
    expect(
      gatewayError.errorMessage,
      'Server is temporarily unavailable. Please try again.',
    );
  });

  test(
    'ServerFailure distinguishes timeouts from offline errors and sanitizes non-JSON 502 responses',
    () {
      final RequestOptions options = RequestOptions(path: 'attendance/today');
      final ServerFailure timeout = ServerFailure.fromDioException(
        DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(timeout.errorCode, 'timeout_error');
      expect(timeout.errorMessage, 'Request timed out. Please try again.');

      final ServerFailure offline = ServerFailure.fromDioException(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
      expect(offline.errorCode, 'network_error');
      expect(offline.errorMessage, 'No Internet Connection');

      final ServerFailure gatewayError = ServerFailure.fromDioException(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          message:
              'This exception was thrown because the response has a status code of 502',
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 502,
            data: '<html>Bad Gateway</html>',
          ),
        ),
      );
      expect(gatewayError.statusCode, 502);
      expect(
        gatewayError.errorMessage,
        'Server is temporarily unavailable. Please try again.',
      );
    },
  );
}
