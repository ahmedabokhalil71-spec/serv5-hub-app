import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:serv5_hub/features/attendance/data/datasource/attendance_device_service.dart';
import 'package:serv5_hub/features/attendance/domain/entities/attendance_device_failure.dart';

void main() {
  group('AttendanceDeviceServiceImpl', () {
    test(
      'requests location permission and uses a fresh accurate position',
      () async {
        int permissionRequests = 0;
        final AttendanceDeviceServiceImpl service = _service(
          checkPermission: () async => LocationPermission.denied,
          requestPermission: () async {
            permissionRequests++;
            return LocationPermission.whileInUse;
          },
        );

        final request = await service.createRequest();

        expect(permissionRequests, 1);
        expect(request.latitude, 30.04442);
        expect(request.longitude, 31.235712);
        expect(request.wifiSsid, isNull);
        expect(request.wifiBssid, isNull);
        expect(request.deviceId, 'platform-device-id');
      },
    );

    test('opens location settings and rejects when GPS is disabled', () async {
      bool settingsOpened = false;
      final AttendanceDeviceServiceImpl service = _service(
        locationServiceStatus: () async => false,
        locationSettingsOpener: () async {
          settingsOpened = true;
          return true;
        },
      );

      await expectLater(
        service.createRequest(),
        throwsA(
          isA<AttendanceDeviceServiceException>().having(
            (AttendanceDeviceServiceException error) => error.issue,
            'issue',
            AttendanceDeviceIssue.locationServiceDisabled,
          ),
        ),
      );
      expect(settingsOpened, isTrue);
    });

    test('opens app settings for permanently denied permission', () async {
      bool settingsOpened = false;
      final AttendanceDeviceServiceImpl service = _service(
        checkPermission: () async => LocationPermission.deniedForever,
        appSettingsOpener: () async {
          settingsOpened = true;
          return true;
        },
      );

      await expectLater(
        service.createRequest(),
        throwsA(
          isA<AttendanceDeviceServiceException>().having(
            (AttendanceDeviceServiceException error) => error.issue,
            'issue',
            AttendanceDeviceIssue.locationPermissionPermanentlyDenied,
          ),
        ),
      );
      expect(settingsOpened, isTrue);
    });

    test('rejects when the user denies the location prompt', () async {
      final AttendanceDeviceServiceImpl service = _service(
        checkPermission: () async => LocationPermission.denied,
        requestPermission: () async => LocationPermission.denied,
      );

      await expectLater(
        service.createRequest(),
        throwsA(
          isA<AttendanceDeviceServiceException>().having(
            (AttendanceDeviceServiceException error) => error.issue,
            'issue',
            AttendanceDeviceIssue.locationPermissionDenied,
          ),
        ),
      );
    });

    test(
      'rejects a position outside the accepted accuracy threshold',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          getCurrentPosition: () async => _position(accuracy: 101),
        );

        await expectLater(
          service.createRequest(),
          throwsA(
            isA<AttendanceDeviceServiceException>().having(
              (AttendanceDeviceServiceException error) => error.issue,
              'issue',
              AttendanceDeviceIssue.inaccurateLocation,
            ),
          ),
        );
      },
    );

    test('maps GPS read exceptions to a location failure', () async {
      final AttendanceDeviceServiceImpl service = _service(
        getCurrentPosition: () async =>
            throw Exception('GPS position unavailable.'),
      );

      await expectLater(
        service.createRequest(),
        throwsA(
          isA<AttendanceDeviceServiceException>().having(
            (AttendanceDeviceServiceException error) => error.issue,
            'issue',
            AttendanceDeviceIssue.locationUnavailable,
          ),
        ),
      );
    });

    test(
      'maps platform errors during location checks to a location failure',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          locationServiceStatus: () async =>
              throw PlatformException(code: 'location_check_failed'),
        );

        await expectLater(
          service.createRequest(),
          throwsA(
            isA<AttendanceDeviceServiceException>().having(
              (AttendanceDeviceServiceException error) => error.issue,
              'issue',
              AttendanceDeviceIssue.locationUnavailable,
            ),
          ),
        );
      },
    );

    test(
      'maps platform errors during permission checks to a location failure',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          checkPermission: () async =>
              throw PlatformException(code: 'permission_check_failed'),
        );

        await expectLater(
          service.createRequest(),
          throwsA(
            isA<AttendanceDeviceServiceException>().having(
              (AttendanceDeviceServiceException error) => error.issue,
              'issue',
              AttendanceDeviceIssue.locationUnavailable,
            ),
          ),
        );
      },
    );

    test(
      'maps platform errors while reading GPS to a location failure',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          getCurrentPosition: () async =>
              throw PlatformException(code: 'position_read_failed'),
        );

        await expectLater(
          service.createRequest(),
          throwsA(
            isA<AttendanceDeviceServiceException>().having(
              (AttendanceDeviceServiceException error) => error.issue,
              'issue',
              AttendanceDeviceIssue.locationUnavailable,
            ),
          ),
        );
      },
    );

    test(
      'sends null Wi-Fi values when the platform cannot read them',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          getWifiName: () async => throw PlatformException(code: 'unavailable'),
          getWifiBssid: () async =>
              throw PlatformException(code: 'unavailable'),
        );

        final request = await service.createRequest();

        expect(request.wifiSsid, isNull);
        expect(request.wifiBssid, isNull);
      },
    );

    test(
      'rejects a mocked GPS position before building attendance request',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          getCurrentPosition: () async => _position(isMocked: true),
        );

        await expectLater(
          service.createRequest(),
          throwsA(
            isA<AttendanceDeviceServiceException>().having(
              (AttendanceDeviceServiceException error) => error.issue,
              'issue',
              AttendanceDeviceIssue.mockLocationDetected,
            ),
          ),
        );
      },
    );

    test(
      'fails explicitly when no real device identifier is available',
      () async {
        final AttendanceDeviceServiceImpl service = _service(
          getDeviceId: () async => null,
        );

        await expectLater(
          service.createRequest(),
          throwsA(
            isA<AttendanceDeviceServiceException>().having(
              (AttendanceDeviceServiceException error) => error.issue,
              'issue',
              AttendanceDeviceIssue.deviceIdUnavailable,
            ),
          ),
        );
      },
    );
  });
}

AttendanceDeviceServiceImpl _service({
  Future<bool> Function()? locationServiceStatus,
  Future<LocationPermission> Function()? checkPermission,
  Future<LocationPermission> Function()? requestPermission,
  Future<bool> Function()? locationSettingsOpener,
  Future<bool> Function()? appSettingsOpener,
  Future<Position> Function()? getCurrentPosition,
  Future<String?> Function()? getDeviceId,
  Future<String?> Function()? getWifiName,
  Future<String?> Function()? getWifiBssid,
}) {
  return AttendanceDeviceServiceImpl(
    locationServiceStatus: locationServiceStatus ?? () async => true,
    locationPermissionChecker:
        checkPermission ?? () async => LocationPermission.whileInUse,
    locationPermissionRequester:
        requestPermission ?? () async => LocationPermission.whileInUse,
    locationSettingsOpener: locationSettingsOpener ?? () async => true,
    appSettingsOpener: appSettingsOpener ?? () async => true,
    positionReader: getCurrentPosition ?? () async => _position(),
    deviceIdReader: getDeviceId ?? () async => 'platform-device-id',
    wifiSsidReader: getWifiName ?? () async => null,
    wifiBssidReader: getWifiBssid ?? () async => null,
  );
}

Position _position({double accuracy = 8, bool isMocked = false}) => Position(
  latitude: 30.04442,
  longitude: 31.235712,
  timestamp: DateTime(2026, 11, 15, 9),
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
  isMocked: isMocked,
);
