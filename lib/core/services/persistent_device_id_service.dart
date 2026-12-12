import 'dart:math';

import '../network/tocken_storage_service.dart';
import '../utils/constants/storage_keys.dart';
import '../utils/shared_prefrences_helper.dart';

/// Creates and persists an app-scoped UUID used to identify this installation.
class PersistentDeviceIdService {
  PersistentDeviceIdService(
    this._prefsHelper, {
    this._tokenStorage,
    Random? secureRandom,
  }) : _secureRandom = secureRandom ?? Random.secure();

  final SharedPrefsHelper _prefsHelper;
  final TokenStorageService? _tokenStorage;
  final Random _secureRandom;

  Future<String> getDeviceId() async {
    final String? secureId = (await _tokenStorage?.getDeviceId())?.trim();
    if (secureId != null && _isUuid(secureId)) {
      return secureId;
    }

    final String? storedId = _prefsHelper
        .getString(StorageKeys.loginDeviceId)
        ?.trim();
    if (storedId != null && _isUuid(storedId)) {
      await _tokenStorage?.saveDeviceId(storedId);
      return storedId;
    }

    final String deviceId = _generateUuidV4();
    await _tokenStorage?.saveDeviceId(deviceId);
    await _prefsHelper.setString(StorageKeys.loginDeviceId, deviceId);
    return deviceId;
  }

  String _generateUuidV4() {
    final List<int> bytes = List<int>.generate(
      16,
      (_) => _secureRandom.nextInt(256),
    );
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final String hex = bytes
        .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  bool _isUuid(String value) => RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);
}
