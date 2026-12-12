import '../../../../core/failure/failures.dart';
import '../../domain/entities/attendance_entity.dart';

enum AttendanceAction { checkIn, checkOut }

abstract class CheckInState {
  const CheckInState();
}

class CheckInInitial extends CheckInState {
  const CheckInInitial();
}

class AttendanceLoading extends CheckInState {
  const AttendanceLoading();
}

class AttendanceLoaded extends CheckInState {
  const AttendanceLoaded(this.attendance);

  final AttendanceEntity? attendance;
}

class CheckInSubmitting extends CheckInState {
  const CheckInSubmitting(this.action);

  final AttendanceAction action;
}

class CheckInSuccess extends CheckInState {
  const CheckInSuccess(this.attendance, this.action);

  final AttendanceEntity attendance;
  final AttendanceAction action;
}

class CheckInFailure extends CheckInState {
  const CheckInFailure(this.failure, this.action);

  final Failure failure;
  final AttendanceAction action;

  String get message => failure.errorMessage;
}

class AttendanceLoadFailure extends CheckInState {
  const AttendanceLoadFailure(this.failure);

  final Failure failure;
}

class EarlyCheckoutRequestSubmitting extends CheckInState {
  const EarlyCheckoutRequestSubmitting();
}

class EarlyCheckoutRequestSuccess extends CheckInState {
  const EarlyCheckoutRequestSuccess({this.message});

  final String? message;
}

class EarlyCheckoutRequestFailure extends CheckInState {
  const EarlyCheckoutRequestFailure(this.failure);

  final Failure failure;
}
