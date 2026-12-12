import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';

class _MapTokenStorage extends TokenStorageService {
  final Map<String, String> values = <String, String>{};

  @override
  Future<void> saveToken(String token) async {
    values['auth_token'] = token.trim();
  }

  @override
  Future<String?> getToken() async => values['auth_token'];

  @override
  Future<void> saveRefreshToken(String refreshToken) async {
    values['auth_refresh_token'] = refreshToken.trim();
  }

  @override
  Future<String?> getRefreshToken() async => values['auth_refresh_token'];

  @override
  Future<String?> getAccessExpiresAt() async =>
      values['auth_access_expires_at'];

  @override
  Future<String?> getRefreshExpiresAt() async =>
      values['auth_refresh_expires_at'];
}

void main() {
  group('TokenStorageService UTC parsing and credential validation', () {
    test(
      'parseBackendUtc normalizes timezone-naive backend timestamps to UTC',
      () {
        final DateTime? parsed = TokenStorageService.parseBackendUtc(
          '2026-12-12 14:30:00',
        );
        expect(parsed, DateTime.utc(2026, 12, 12, 14, 30));
      },
    );

    test('parseBackendUtc converts offset timestamps to UTC', () {
      final DateTime? parsed = TokenStorageService.parseBackendUtc(
        '2026-12-12T16:30:00+02:00',
      );
      expect(parsed, DateTime.utc(2026, 12, 12, 14, 30));
      expect(TokenStorageService.parseBackendUtc('   '), isNull);
      expect(TokenStorageService.parseBackendUtc(null), isNull);
    });

    test(
      'resolveUtcExpiryIso prefers explicit expiresAt over expiresInSeconds',
      () {
        final DateTime base = DateTime.utc(2026, 12, 12, 10, 0);
        expect(
          TokenStorageService.resolveUtcExpiryIso(
            expiresAt: '2026-12-12 12:00:00',
            expiresInSeconds: 900,
            nowUtc: base,
          ),
          '2026-12-12T12:00:00.000Z',
        );
        expect(
          TokenStorageService.resolveUtcExpiryIso(
            expiresInSeconds: 900,
            nowUtc: base,
          ),
          '2026-12-12T10:15:00.000Z',
        );
      },
    );

    test(
      'hasValidSessionCredentials rejects expired tokens without refresh',
      () async {
        final _MapTokenStorage storage = _MapTokenStorage();
        expect(await storage.hasValidSessionCredentials(), isFalse);

        storage.values['auth_token'] = 'access-1';
        storage.values['auth_access_expires_at'] = DateTime.now()
            .toUtc()
            .subtract(const Duration(minutes: 5))
            .toIso8601String();
        expect(await storage.hasValidSessionCredentials(), isFalse);

        // Adding an unexpired refresh token makes the session restorable.
        storage.values['auth_refresh_token'] = 'refresh-1';
        storage.values['auth_refresh_expires_at'] = DateTime.now()
            .toUtc()
            .add(const Duration(days: 7))
            .toIso8601String();
        expect(await storage.hasValidSessionCredentials(), isTrue);

        // Once refresh token is also expired, credentials are invalid.
        storage.values['auth_refresh_expires_at'] = DateTime.now()
            .toUtc()
            .subtract(const Duration(minutes: 1))
            .toIso8601String();
        expect(await storage.hasValidSessionCredentials(), isFalse);
      },
    );
  });
}
