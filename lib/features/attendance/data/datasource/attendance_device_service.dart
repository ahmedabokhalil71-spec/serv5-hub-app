import 'dart:async';

import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../../../../core/services/persistent_device_id_service.dart';
import '../../domain/entities/attendance_device_failure.dart';
import '../models/check_in_request_model.dart';

abstract interface class AttendanceDeviceService {
  Future<CheckInRequestModel> createRequest();
}

class AttendanceDeviceServiceException implements Exception {
  const AttendanceDeviceServiceException(this.issue);

  final AttendanceDeviceIssue issue;
}

class AttendanceDeviceServiceImpl implements AttendanceDeviceService {
  AttendanceDeviceServiceImpl({
    AndroidId? androidId,
    DeviceInfoPlugin? deviceInfo,
    NetworkInfo? networkInfo,
    this.persistentDeviceIdService,
    this.locationServiceStatus,
    this.locationPermissionChecker,
    this.locationPermissionRequester,
    this.locationSettingsOpener,
    this.appSettingsOpener,
    this.positionReader,
    this.deviceIdReader,
    this.wifiSsidReader,
    this.wifiBssidReader,
  }) : _androidId = androidId ?? const AndroidId(),
       _deviceInfo = deviceInfo ?? DeviceInfoPlugin(),
       _networkInfo = networkInfo ?? NetworkInfo();

  static const double minimumLocationAccuracyMeters = 100;
  static const Duration locationTimeout = Duration(seconds: 20);

  final AndroidId _androidId;
  final DeviceInfoPlugin _deviceInfo;
  final NetworkInfo _networkInfo;
  final PersistentDeviceIdService? persistentDeviceIdService;
  final Future<bool> Function()? locationServiceStatus;
  final Future<LocationPermission> Function()? locationPermissionChecker;
  final Future<LocationPermission> Function()? locationPermissionRequester;
  final Future<bool> Function()? locationSettingsOpener;
  final Future<bool> Function()? appSettingsOpener;
  final Future<Position> Function()? positionReader;
  final Future<String?> Function()? deviceIdReader;
  final Future<String?> Function()? wifiSsidReader;
  final Future<String?> Function()? wifiBssidReader;

  @override
  Future<CheckInRequestModel> createRequest() async {
    final Position position = await _getCurrentPosition();
    final String deviceId = await _getDeviceId();
    final String? wifiSsid = await _readWifiValue(
      wifiSsidReader ?? _networkInfo.getWifiName,
    );
    final String? wifiBssid = await _readWifiValue(
      wifiBssidReader ?? _networkInfo.getWifiBSSID,
    );

    return CheckInRequestModel(
      deviceId: deviceId,
      latitude: position.latitude,
      longitude: position.longitude,
      wifiSsid: wifiSsid,
      wifiBssid: wifiBssid,
    );
  }

  Future<Position> _getCurrentPosition() async {
    try {
      final bool isLocationEnabled =
          await (locationServiceStatus ??
              Geolocator.isLocationServiceEnabled)();
      if (!isLocationEnabled) {
        await (locationSettingsOpener ?? Geolocator.openLocationSettings)();
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.locationServiceDisabled,
        );
      }

      LocationPermission permission =
          await (locationPermissionChecker ?? Geolocator.checkPermission)();
      if (permission == LocationPermission.denied) {
        permission =
            await (locationPermissionRequester ??
                Geolocator.requestPermission)();
      }
      if (permission == LocationPermission.deniedForever) {
        await (appSettingsOpener ?? Geolocator.openAppSettings)();
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.locationPermissionPermanentlyDenied,
        );
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.locationPermissionDenied,
        );
      }

      final Position position =
          await (positionReader ??
              () => Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.high,
                  timeLimit: locationTimeout,
                ),
              ))();
      if (position.isMocked) {
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.mockLocationDetected,
        );
      }
      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          position.latitude < -90 ||
          position.latitude > 90 ||
          position.longitude < -180 ||
          position.longitude > 180) {
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.locationUnavailable,
        );
      }
      if (!position.accuracy.isFinite ||
          position.accuracy <= 0 ||
          position.accuracy > minimumLocationAccuracyMeters) {
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.inaccurateLocation,
        );
      }
      return position;
    } on AttendanceDeviceServiceException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.locationServiceDisabled,
      );
    } on PermissionDeniedException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.locationPermissionDenied,
      );
    } on TimeoutException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.locationUnavailable,
      );
    } on PlatformException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.locationUnavailable,
      );
    } on MissingPluginException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.locationUnavailable,
      );
    } on Exception {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.locationUnavailable,
      );
    }
  }

  Future<String> _getDeviceId() async {
    try {
      final String? deviceId = deviceIdReader != null
          ? await deviceIdReader!()
          : persistentDeviceIdService != null
          ? await persistentDeviceIdService!.getDeviceId()
          : await _readPlatformDeviceId();
      if (deviceId == null || deviceId.trim().isEmpty) {
        throw const AttendanceDeviceServiceException(
          AttendanceDeviceIssue.deviceIdUnavailable,
        );
      }
      return deviceId.trim();
    } on AttendanceDeviceServiceException {
      rethrow;
    } on MissingPluginException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.deviceIdUnavailable,
      );
    } on PlatformException {
      throw const AttendanceDeviceServiceException(
        AttendanceDeviceIssue.deviceIdUnavailable,
      );
    }
  }

  Future<String?> _readPlatformDeviceId() async {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => _androidId.getId(),
      TargetPlatform.iOS => (await _deviceInfo.iosInfo).identifierForVendor,
      TargetPlatform.windows => (await _deviceInfo.windowsInfo).deviceId,
      TargetPlatform.macOS => (await _deviceInfo.macOsInfo).systemGUID,
      TargetPlatform.linux => (await _deviceInfo.linuxInfo).machineId,
      TargetPlatform.fuchsia => null,
    };
  }

  Future<String?> _readWifiValue(Future<String?> Function() readValue) async {
    try {
      final String? value = await readValue();
      if (value == null) return null;
      final String normalized = value.replaceAll('"', '').trim();
      if (normalized.isEmpty ||
          normalized.toLowerCase() == '<unknown ssid>' ||
          normalized == '02:00:00:00:00:00') {
        return null;
      }
      return normalized;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on UnsupportedError {
      return null;
    }
  }
}
