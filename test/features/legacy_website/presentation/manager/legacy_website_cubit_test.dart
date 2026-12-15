import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/features/legacy_website/presentation/manager/legacy_website_cubit.dart';
import 'package:serv5_hub/features/legacy_website/presentation/manager/legacy_website_state.dart';
import 'package:webview_flutter/webview_flutter.dart';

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

    test('allows CAPTCHA and bootstrap URLs only in subframes', () {
      const List<String> allowedSubframes = <String>[
        'about:blank',
        'about:srcdoc',
        'https://sup.serv5.net/admin/authentication',
        'https://www.google.com/recaptcha/api2/anchor?ar=1&k=test',
        'https://www.google.com/recaptcha/api2/bframe?hl=ar&v=test',
        'https://www.google.com/recaptcha/enterprise/anchor?k=test',
        'https://google.com/recaptcha/api/fallback?k=test',
        'https://recaptcha.google.com/recaptcha/api2/anchor',
        'https://www.recaptcha.net/recaptcha/api2/anchor',
        'https://recaptcha.net/recaptcha/api2/bframe',
        'https://www.gstatic.com/recaptcha/releases/test/frame.html',
        'https://challenges.cloudflare.com/cdn-cgi/challenge-platform/h/b/turnstile',
        'https://hcaptcha.com/1/api.js',
        'https://newassets.hcaptcha.com/captcha/v1/test/static/hcaptcha.html',
      ];

      for (final String url in allowedSubframes) {
        expect(
          LegacyWebsiteCubit.isAllowedNavigationRequest(
            NavigationRequest(url: url, isMainFrame: false),
          ),
          isTrue,
          reason: 'Subframe should allow $url',
        );
      }

      // Main-frame navigation must still reject third-party CAPTCHA and bootstrap URLs.
      const List<String> blockedMainFrames = <String>[
        'about:blank',
        'https://www.google.com/recaptcha/api2/anchor?ar=1&k=test',
        'https://challenges.cloudflare.com/turnstile',
        'https://newassets.hcaptcha.com/captcha/v1/test',
      ];
      for (final String url in blockedMainFrames) {
        expect(
          LegacyWebsiteCubit.isAllowedNavigationRequest(
            NavigationRequest(url: url, isMainFrame: true),
          ),
          isFalse,
          reason: 'Main frame must reject $url',
        );
      }

      // Subframe navigation must reject non-HTTPS, non-CAPTCHA Google paths, and spoofed hosts.
      const List<String> blockedSubframes = <String>[
        'http://www.google.com/recaptcha/api2/anchor',
        'https://www.google.com/',
        'https://www.google.com/search?q=test',
        'https://www.google.com/intl/en/policies/privacy/',
        'https://www.google.com/recaptcha/../search?q=test',
        'https://www.google.com/recaptcha-evil/frame',
        'https://evilhcaptcha.com/challenge',
        'https://challenges.cloudflare.com.evil.example.com/',
        'https://evil.example.com/iframe',
        'javascript:alert(1)',
        'file:///etc/passwd',
      ];
      for (final String url in blockedSubframes) {
        expect(
          LegacyWebsiteCubit.isAllowedNavigationRequest(
            NavigationRequest(url: url, isMainFrame: false),
          ),
          isFalse,
          reason: 'Subframe must reject $url',
        );
      }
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
