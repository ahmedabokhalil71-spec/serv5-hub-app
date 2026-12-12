import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/features/legacy_website/presentation/manager/legacy_website_cubit.dart';
import 'package:serv5_hub/features/legacy_website/presentation/manager/legacy_website_state.dart';

void main() {
  group('LegacyWebsiteCubit URL allowlist and error state lifecycle', () {
    test('allows only exact https://sup.serv5.net host', () {
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl(
          'https://sup.serv5.net/admin/timesheets/timekeeping',
        ),
        isTrue,
      );
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl(
          'HTTPS://SUP.SERV5.NET/login',
        ),
        isTrue,
      );

      // Reject non-HTTPS schemes.
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl('http://sup.serv5.net/login'),
        isFalse,
      );
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl('javascript:alert(1)'),
        isFalse,
      );
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl('file:///etc/passwd'),
        isFalse,
      );

      // Reject spoofed hosts and substring bypasses.
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl(
          'https://evil.example.com/?redirect=https://sup.serv5.net',
        ),
        isFalse,
      );
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl(
          'https://sup.serv5.net.evil.example.com/admin',
        ),
        isFalse,
      );
      expect(
        LegacyWebsiteCubit.isAllowedNavigationUrl(
          'https://sub.sup.serv5.net/admin',
        ),
        isFalse,
      );
    });

    test(
      'main-frame error is not overwritten by trailing onPageFinished',
      () async {
        final LegacyWebsiteCubit cubit = LegacyWebsiteCubit(
          configureController: false,
        );
        addTearDown(cubit.close);

        cubit.handlePageStartedForTesting();
        expect(cubit.state.status, LegacyWebsiteStatus.loading);

        cubit.handleMainFrameErrorForTesting('ERR_NAME_NOT_RESOLVED');
        expect(cubit.state.status, LegacyWebsiteStatus.failure);
        expect(cubit.state.errorMessage, 'ERR_NAME_NOT_RESOLVED');

        await cubit.handlePageFinishedForTesting();
        expect(cubit.state.status, LegacyWebsiteStatus.failure);
        expect(cubit.state.errorMessage, 'ERR_NAME_NOT_RESOLVED');
      },
    );
  });
}
