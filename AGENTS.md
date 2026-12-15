# Serv5 Hub

Flutter client for Serv5 company apps. One pub package, feature-first Clean
Architecture; feature code lives under `lib/features/{attendance,auth,home,legacy_website,notifications,profile,requests,tasks}/`.

## Read first

- `.github/copilot-instructions.md` is the canonical source for architecture,
  file organization, refactoring, and scope rules. Read it before code changes.
- Focused rules and workflows live in `.agents/rules/` and `.agents/workflows/`
  (architecture, design system, networking, create/modify feature, API
  collection, debugging). They are not surfaced automatically; open the
  matching one explicitly.
- `docs/Serv5_Hub_Complete_API.postman_collection.json` and
  `docs/MOBILE_API_DOCUMENTATION.md` are the API contract docs. Read them before
  changing endpoints, payloads, or response models.

## Commands

```shell
flutter pub get
flutter analyze
flutter test
flutter test test/features/attendance/presentation/manager/check_in_cubit_test.dart
flutter test --plain-name "restores today attendance"
flutter run --dart-define=BASE_URL=https://hub.serv5group.com/api/v1/
```

- No code generation (`build_runner`, freezed, json_serializable) and no CI
  workflows. Models and serialization are hand-written.
- Format only files you touch (e.g. `dart format lib/... test/...`).
  `dart format lib test` currently rewrites unrelated pre-existing files.

## Verification baseline (2026-11-16)

- `flutter analyze` is clean.
- `flutter test` passes the 30 focused tests but currently fails
  `test/widget_test.dart:224`: after a `/login` -> `/home` re-entry following
  checkout it still finds an `attendance-action` widget. Re-run it before
  assuming your change caused the failure.
- Widget tests need the setup in `test/widget_test.dart`: `getIt.reset()`,
  mocked `SharedPreferences`, `EasyLocalization.ensureInitialized()`, an
  `ApiService` built with a stubbed `customDio` plus `dio` interceptors, a
  390x844 test view, and teardown resets.

## Structure and wiring

- Mandatory feature layout: `data/{datasource,models,repo}`,
  `domain/{entities,repo,usecases}`, `presentation/{manager,view,view/widgets}`.
  Use those exact names; never introduce `data_sources`, `repos`, or
  `use_case`. `domain/` must stay pure Dart.
- Dependency direction: `View -> Cubit -> Use Case -> Repository contract ->
  Repository impl -> DataSource`. Cubits do not call repositories or data
  sources directly.
- Shared code belongs in `lib/core/`. One independent screen per
  `<screen_name>_view.dart`; do not add sibling `*_body.dart` files.
- DI is getIt in `lib/core/di/service_locator.dart`. `main.dart` bootstraps
  `SharedPreferences` -> `SharedPrefsHelper` -> `TokenStorageService` ->
  `AuthSessionManager` -> `ApiService.create(...)`, then calls
  `registerAuthDependencies()` / `ensureHomeDependencies()`. Registrations use
  `isRegistered` guards because `test/widget_test.dart` pre-registers fakes;
  any new dependency used by the widget tree must also be added to that test.
- Routing: add paths/names in `lib/core/navigation/app_routes.dart`, then the
  `GoRoute` and its route-level `BlocProvider` in
  `lib/core/navigation/app_routing.dart`. Navigate with
  `context.pushNamed` / `goNamed` / `pop` from
  `navigation_context_extension.dart`.
- `AppRouter.evaluateRedirect` enforces a default-deny auth guard allowing only
  public routes (`/splash`, `/session-check`, `/login`) when unauthenticated,
  and enforces role checks for admin routes (`/absences`, `/attendance-overview`,
  `/early-checkout-requests`).
- `AppExtraCodec` preserves only `String` / `num` / `bool` route `extra` values.
  Pass complex state through query parameters or reload it instead.
- `AuthSessionManager` is GoRouter's `refreshListenable`. Token attachment,
  401 refresh/retry, and session-epoch handling are centralized in `ApiService`;
  do not duplicate refresh logic in data sources or repositories.

## Networking

- Inject `ApiService`; never create `Dio` in a datasource or repository.
  Endpoint constants live in `ApisEndpoints`
  (`lib/core/network/api_end_points.dart`), with relative paths such as
  `auth/login`.
- Base URL comes from `--dart-define=BASE_URL=...`; the default is
  `https://hub.serv5group.com/api/v1/`.
- `ApiService` returns `Either<Failure, dynamic>` and maps Dio errors via
  `ServerFailure.fromDioException` (including `{error: {code, details}}` and
  field errors). Data sources fold and throw `Failure`; repositories return
  `Left`.
- Success envelope is `{success, message, data}`. The interceptor adds
  `Authorization` when a session token exists, `X-Visitor-Token` when available,
  and `Accept-Language` (stored locale, fallback `ar`). Use
  `ApiService.skipAuthExtraKey` / `skipAuthRefreshExtraKey` for unauthenticated
  calls.
- Add every public/auth endpoint to `ApiService._isPublicOrAuthEndpoint`,
  otherwise the interceptor tries to attach and refresh a token.

## UI

- `app.dart` initializes both `flutter_screenutil_plus` and
  `flutter_screenutil` at a 390x844 design size. Auth screens currently import
  `flutter_screenutil`; home/core code imports `flutter_screenutil_plus`. Both
  expose `.w`, `.h`, `.r`, `.sp`.
- Reuse `lib/core/widgets/`; style with `context.colors.*` and
  `FontStyles.*(context)`; space with `context.gapH(...)` / `gapW(...)` rather
  than raw sizes.
- Some existing auth copy is still hardcoded; do not copy that pattern for new
  or changed text.
- Localization is easy_localization from `assets/translations/`. Add every new
  key to `ar.json` and `en.json`; do not hardcode user-facing strings. Both app
  startup locale and API `Accept-Language` fallback default to `en` when no
  locale is stored.

## Gotchas

- Firebase/FCM dependencies and `NotificationService` exist, but nothing calls
  `init()` and no `google-services.json` / `GoogleService-Info.plist` is
  present. Do not assume push notifications are wired.
- Keep the misspelled public paths `tocken_storage_service.dart` and
  `shared_prefrences_helper.dart` (and `SharedPrefsHelper`); renaming requires
  updating all imports and tests.
- Android application id is `com.serv5group.serv5hub` (iOS bundle id is still
  the placeholder `com.example.serv5Hub`). Release builds require an untracked
  `android/key.properties` or `SERV5_KEYSTORE_*` CI environment variables.
  Confirm production IDs and signing credentials before release work.
- `lib/main.dart` re-exports `app.dart`, so `package:serv5_hub/main.dart`
  exposes `App` / `Serv5HubApp`.
- `analysis_options.yaml` analyzes `lib/` and `test/` only; `android/`, `ios/`,
  `web/`, `windows/`, `macos/`, `linux/`, and `build/` are excluded.
