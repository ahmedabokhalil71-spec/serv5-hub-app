import '../../manager/home_state.dart';

const String greetingFallbackName = 'Serv5';

String greetingFirstName(String? fullName) {
  final String trimmed = fullName?.trim() ?? '';
  if (trimmed.isEmpty) return greetingFallbackName;
  return trimmed;
}

String homeGreetingKey(HomeGreetingPeriod period) => switch (period) {
  HomeGreetingPeriod.morning => 'home.greetingMorning',
  HomeGreetingPeriod.afternoon => 'home.greetingAfternoon',
  HomeGreetingPeriod.evening => 'home.greetingEvening',
};
