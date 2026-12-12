import '../../domain/entities/early_checkout_request_entity.dart';

class EarlyCheckoutRequestsState {
  const EarlyCheckoutRequestsState({
    this.requests = const <EarlyCheckoutRequestEntity>[],
    this.statusFilter = 'pending',
    this.isLoading = false,
    this.processingAttendanceId,
    this.errorMessage,
    this.feedbackMessage,
    this.isUnauthorized = false,
    this.isForbidden = false,
  });

  final List<EarlyCheckoutRequestEntity> requests;
  final String statusFilter;
  final bool isLoading;
  final String? processingAttendanceId;
  final String? errorMessage;
  final String? feedbackMessage;
  final bool isUnauthorized;
  final bool isForbidden;

  EarlyCheckoutRequestsState copyWith({
    List<EarlyCheckoutRequestEntity>? requests,
    String? statusFilter,
    bool? isLoading,
    String? processingAttendanceId,
    bool clearProcessingAttendanceId = false,
    String? errorMessage,
    bool clearError = false,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isUnauthorized,
    bool? isForbidden,
  }) => EarlyCheckoutRequestsState(
    requests: requests ?? this.requests,
    statusFilter: statusFilter ?? this.statusFilter,
    isLoading: isLoading ?? this.isLoading,
    processingAttendanceId: clearProcessingAttendanceId
        ? null
        : processingAttendanceId ?? this.processingAttendanceId,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    feedbackMessage: clearFeedback
        ? null
        : feedbackMessage ?? this.feedbackMessage,
    isUnauthorized: isUnauthorized ?? this.isUnauthorized,
    isForbidden: isForbidden ?? this.isForbidden,
  );
}
