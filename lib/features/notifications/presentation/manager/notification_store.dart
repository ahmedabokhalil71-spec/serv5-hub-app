import 'package:flutter/foundation.dart';

class NotificationStore {
  NotificationStore._();

  static final ValueNotifier<Set<int>> readIndexes = ValueNotifier<Set<int>>(
    <int>{3, 4},
  );

  static int get unreadCount => 5 - readIndexes.value.length;

  static void reset() {
    readIndexes.value = <int>{3, 4};
  }
}
