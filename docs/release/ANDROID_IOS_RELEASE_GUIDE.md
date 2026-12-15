---
title: Serv5 Hub — Complete Android & iOS Release Preparation Guide
project: serv5-hub-app
application_id: com.serv5group.serv5hub
version: 1.0.0+2
date: 2026-12-13
tags:
  - serv5-hub
  - flutter
  - android
  - ios
  - release
  - google-play
  - app-store
  - signing
---

# Serv5 Hub — Complete Android & iOS Release Preparation Guide

Comprehensive technical reference documenting the end-to-end Android and iOS release preparation for **Serv5 Hub** (`/Users/alimohamed/Desktop/projects/serv5-hub-app`), intended for Obsidian archival, onboarding new developers, setting up a fresh Mac, repeating future releases, and troubleshooting build/signing issues.

> [!IMPORTANT]
> **Security Policy:** This document intentionally contains **no passwords, private keys, tokens, or secret file contents**. Never commit `android/key.properties`, `*.jks`, `*.keystore`, `.p12`, or `.mobileprovision` files to Git.

---

## Table of Contents

- [[#1. Project Baseline & Attribution Summary]]
- [[#2. Android Release Preparation]]
  - [[#2.1 Android Initial Audit]]
  - [[#2.2 Android Application Identity]]
  - [[#2.3 Android Launcher Icon]]
  - [[#2.4 Android Upload Keystore & Signing]]
  - [[#2.5 Android Release Build]]
  - [[#2.6 Android Google Play Preparation]]
- [[#3. iOS Release Preparation]]
  - [[#3.1 iOS Initial Inspection]]
  - [[#3.2 iOS Application Identity]]
  - [[#3.3 Apple Developer & App Store Connect]]
  - [[#3.4 iOS Files and Configuration]]
  - [[#3.5 iOS Build and Distribution]]
  - [[#3.6 iOS Remaining Tasks]]
- [[#4. Complete Changed Files Inventory]]
- [[#5. Repeatable Release Checklists]]
  - [[#5.1 Android Release Checklist]]
  - [[#5.2 iOS Release Checklist]]
- [[#6. Troubleshooting Reference]]
- [[#7. Final Project Status]]

---

## 1. Project Baseline & Attribution Summary

To avoid misattributing pre-existing work, changes in the repository are separated into five distinct categories verified via `git log`, `git diff`, and filesystem inspection:

| Category | Scope & Verified Source |
| :--- | :--- |
| **1. Pre-existing project configuration** | Initial Flutter template (`3f01eb1`), Android/iOS location & Wi-Fi permissions (`4e57a8e`), fail-closed Gradle signing guard + backup/data-extraction XML rules + legacy Android/iOS app icons + CocoaPods `Podfile`/`Podfile.lock` (`b42e47a`), HTTPS-only API/WebView enforcement, and `kDebugMode`-guarded `PrettyDioLogger`. |
| **2. Changes made during iOS preparation** | Bundle ID migration `com.example.serv5Hub` → `com.serv5group.serv5hub` (`a598f20`), Xcode Team (`C2Y84Q9T6Y`), display name, business category, and `MARKETING_VERSION` (`01f168a`), plus uncommitted local Xcode changes (`MARKETING_VERSION = 1.0.1`, `[CP] Embed Pods Frameworks` paths, `FlutterGeneratedPluginSwiftPackage` reference) and uncommitted `pubspec.yaml` bump (`1.0.0+1` → `1.0.0+2`). |
| **3. Changes made during Android preparation** | Android `applicationId` & `namespace` migration to `com.serv5group.serv5hub`, `MainActivity.kt` move/package update, Android 8+ adaptive launcher icon generation (`mipmap-anydpi-v26`, `values/colors.xml`, 5 foreground PNG densities), `AGENTS.md` update, complete Android signing reset to `android/serv5-upload-key.jks` + `android/key.properties`, and verified signed release `.aab` build. |
| **4. Manual steps performed by the developer** | Interactive `keytool` keystore generation and verification in local Terminal, local `android/key.properties` password entry, Xcode Signing & Capabilities / Archive / Distribute operations, and external Apple Developer / App Store Connect / TestFlight setup (external dashboard state is marked **Not verified** where not inspectable from the repo). |
| **5. Remaining tasks** | Physical-device release testing (Android & iOS), secure off-machine company backup of `android/serv5-upload-key.jks` and passwords, Google Play Console setup & Internal Testing upload, resolving iOS `MARKETING_VERSION` (`1.0.1`) vs `pubspec.yaml` (`1.0.0+2`) alignment, resolving TestFlight tester access, and store listing/privacy/review submissions. |

### Verified Toolchain Baseline (2026-12-13)

- **Flutter:** `3.47.7` (channel `stable`)
- **Dart:** `3.13.5` (`pubspec.yaml` SDK constraint: `^3.13.0`)
- **Android SDK:** `36.1.0` (`compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, `ndkVersion = 28.2.13676358` via Flutter Gradle plugin defaults)
- **Android Build Stack:** AGP `9.1.0`, Gradle `9.3.1`, Kotlin `2.4.0`, Java 17 compile target, Android Studio bundled OpenJDK `21.0.10` (`/Applications/Android Studio.app/Contents/jbr/Contents/Home`)
- **iOS Build Stack:** Xcode `27.2` (`27B52`), CocoaPods `1.16.2`, `IPHONEOS_DEPLOYMENT_TARGET = 15.0`
- **App Version (`pubspec.yaml`):** `1.0.0+2` (`versionName = 1.0.0`, `versionCode = 2`)

---

## 2. Android Release Preparation

### 2.1 Android Initial Audit

Before making any changes, a strict read-only audit of the Android project established the following baseline:

| Area | Pre-Preparation State | Issue / Risk & Why It Mattered |
| :--- | :--- | :--- |
| **`applicationId` & `namespace`** | `com.example.serv5_hub` in `android/app/build.gradle.kts` | **Blocker.** Google Play rejects `com.example.*` package IDs, and an app's `applicationId` is permanent after first upload. |
| **`MainActivity.kt`** | `android/app/src/main/kotlin/com/example/serv5_hub/MainActivity.kt` (`package com.example.serv5_hub`) | **Blocker.** Must align with `namespace` so `.MainActivity` manifest resolution and generated `R` references stay consistent. |
| **SDK Versions** | `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, `ndkVersion = 28.2.13676358` | **Ready.** Satisfies Google Play target API requirements via Flutter Gradle plugin defaults. |
| **Core Library Desugaring** | Enabled (`com.android.tools:desugar_jdk_libs:2.1.4`) | **Ready.** Required by `flutter_local_notifications: ^19.4.1`. |
| **Permissions (`AndroidManifest.xml`)** | `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` | **Ready.** All justified by API/WebView calls and attendance check-in GPS + Wi-Fi SSID/BSSID reads in `lib/features/attendance/data/datasource/attendance_device_service.dart`. |
| **Backup & Data Extraction** | `android:allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml` excluding `sharedpref`, `database`, `file` | **Ready.** Prevents Android Auto Backup from restoring stale encrypted storage keys (`flutter_secure_storage`) or session tokens. |
| **Launcher Icon** | Legacy `mipmap-{mdpi..xxxhdpi}/ic_launcher.png` only; no `mipmap-anydpi-v26/ic_launcher.xml` | **Needs Configuration.** Android 8+ launchers wrap legacy icons inside system masks, causing visual clipping or letterboxing. |
| **Release Signing Config** | Fail-closed signing guard in `android/app/build.gradle.kts` + local `android/upload-keystore.jks` and `android/key.properties` | **Risk / Blocker.** Existing local keystore had unknown ownership and unconfirmed company backup status. Losing an upload key requires a Play Console key reset. |
| **R8 / ProGuard** | No custom `proguard-rules.pro`; Flutter Gradle plugin enables `isMinifyEnabled = true` and `isShrinkResources = true` by default in release | **Ready (Verify on Build).** Kept Flutter's built-in R8 minification/shrinking and plugin consumer rules without adding speculative broad keep rules. |
| **Firebase & Notifications** | `firebase_core`, `firebase_messaging`, `flutter_local_notifications` in `pubspec.yaml`; no `google-services.json`, no Google Services Gradle plugin, `NotificationService` never invoked in `main.dart` | **Deferred.** Current app functionality does not require FCM push; however, bundled plugins still merge permissions/Play Services SDKs (relevant for Play Console Data Safety). Also noted `@mipmap/launcher_icon` bug in `lib/core/services/notification_service.dart:90` for future FCM work. |
| **Local Environment Proxy** | `HTTP_PROXY` set without `NO_PROXY` | **Environment Warning.** Caused `flutter doctor -v` TLS handshake errors and `flutter test` loopback WebSocket `403` errors unless `NO_PROXY=localhost,127.0.0.1` was set. |

---

### 2.2 Android Application Identity

- **Approved Production Application ID:** `com.serv5group.serv5hub`
- **Approved Namespace:** `com.serv5group.serv5hub`
- **MainActivity Migration:**
  - **Old path:** `android/app/src/main/kotlin/com/example/serv5_hub/MainActivity.kt` (`package com.example.serv5_hub`)
  - **New path:** `android/app/src/main/kotlin/com/serv5group/serv5hub/MainActivity.kt` (`package com.serv5group.serv5hub`)
  - The old `android/app/src/main/kotlin/com/example/` directory was removed.
- **Files Modified:**
  - `android/app/build.gradle.kts` — updated `namespace` and `applicationId` to `com.serv5group.serv5hub` and removed placeholder `TODO(company-admin)` comment.
  - `android/app/src/main/kotlin/com/serv5group/serv5hub/MainActivity.kt` — moved and updated `package` declaration; class body (`class MainActivity : FlutterActivity()`) preserved unchanged.
  - `AGENTS.md` — updated Android application ID note.

#### Identity Verification Commands

```bash
# Confirm no remaining old Android application ID references in source/config/docs
grep -rn "com\.example\.serv5_hub" android/ lib/ test/ AGENTS.md

# Confirm MainActivity location and package declaration
cat android/app/src/main/kotlin/com/serv5group/serv5hub/MainActivity.kt

# Confirm namespace and applicationId in Gradle
grep -n -E "namespace|applicationId" android/app/build.gradle.kts
```

---

### 2.3 Android Launcher Icon

- **Original Artwork:** `assets/icons/serv5_icon.png` (`1024×1024`, 8-bit RGB, pure `#FFFFFF` background). Preserved unmodified.
- **Safe-Zone Analysis:** Measuring non-white pixels in `assets/icons/serv5_icon.png` showed a maximum radial extent of `434.0 px` (`84.8%` of half-width), exceeding Android 8+'s `66dp / 108dp` (`61.1%`) circular adaptive-icon safe zone. Placing the unpadded artwork directly in an adaptive foreground would clip the `"SERV5"` pill on circular masks.
- **Adaptive Layer Design:**
  - **Background:** Solid `#FFFFFF` defined in `android/app/src/main/res/values/colors.xml` (`@color/ic_launcher_background`).
  - **Foreground:** Padded `assets/icons/serv5_icon.png` (`1024×1024`) into a `1480×1480` `#FFFFFF` master (~`69.2%` scale, fitting the entire logo inside `96%` of the `66dp` safe circle with zero logo redesign and zero parallax edge seams), then downsampled to all 5 standard `108dp` Android densities.
  - **Legacy Fallback:** All 5 pre-existing `mipmap-*/ic_launcher.png` files (`48×48` through `192×192`) were preserved untouched for Android < 8.0.
  - **iOS Icons:** Untouched.

#### Generated Adaptive Icon Files

| File Path | Size / Type | Purpose |
| :--- | :--- | :--- |
| `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` | XML | Android 8+ `<adaptive-icon>` combining `@color/ic_launcher_background` and `@mipmap/ic_launcher_foreground` |
| `android/app/src/main/res/values/colors.xml` | XML | Defines `ic_launcher_background` = `#FFFFFF` |
| `android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png` | `108×108` PNG | `mdpi` adaptive foreground |
| `android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png` | `162×162` PNG | `hdpi` adaptive foreground |
| `android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png` | `216×216` PNG | `xhdpi` adaptive foreground |
| `android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png` | `324×324` PNG | `xxhdpi` adaptive foreground |
| `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png` | `432×432` PNG | `xxxhdpi` adaptive foreground |

#### Verification Commands

```bash
cat android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml
cat android/app/src/main/res/values/colors.xml
file android/app/src/main/res/mipmap-*/ic_launcher_foreground.png
file android/app/src/main/res/mipmap-*/ic_launcher.png
```

---

### 2.4 Android Upload Keystore & Signing

#### Core Concepts

- **Upload Key:** The private key stored in `android/serv5-upload-key.jks` used by Serv5 developers/CI to sign `.aab` bundles uploaded to Google Play Console.
- **Google Play App Signing Key:** Managed securely by Google Play. When you upload an `.aab` signed with your Upload Key, Google verifies the upload signature, re-signs the final APKs distributed to users with the App Signing Key, and allows an Upload Key reset if the upload key is ever lost or compromised.
- **Local Keystore (`android/serv5-upload-key.jks`):** Binary JKS/PKCS12 container holding the private upload key and its self-signed X.509 certificate (gitignored, mode `0600`).
- **`android/key.properties`:** Local, gitignored properties file (mode `0600`) telling Gradle where the keystore lives and which alias/passwords to use during release builds. Never committed to Git.

#### Chronological Signing Reset Record

1. **Discovery of Original Files:** Initial audit found `android/upload-keystore.jks` (`2,238 bytes`, `0600`) and `android/key.properties` (`122 bytes`, `0600`), both gitignored in `android/.gitignore`.
2. **Uncertainty & Safety Gate:** Ownership, provenance, and external company backup status of `upload-keystore.jks` could not be confirmed. Rather than risking a first Google Play upload with an unverified key, signing was gated.
3. **Initial External Backup:** Preserved both old files outside the repository in `/Users/alimohamed/.serv5-hub-signing-backup-20261213` (mode `0700`, files `0600`).
4. **First Replacement Attempt (Password Mismatch):** Developer generated an initial `android/serv5-upload-key.jks` (`2,728 bytes`), but subsequent `keytool -list` failed with `keystore password was incorrect`. The unverified file was archived into `/Users/alimohamed/.serv5-hub-signing-backup-20261213/serv5-upload-key-unverified-20261213.jks`.
5. **Complete Cleanup (Explicit Developer Authorization):** Since this is a first-ever Google Play upload, the developer authorized a full clean reset:
   - Deleted old project files: `android/upload-keystore.jks`, `android/serv5-upload-key.jks`, `android/key.properties`.
   - Verified and deleted the temporary external backup directory `/Users/alimohamed/.serv5-hub-signing-backup-20261213`.
6. **Fresh Keystore Generation:** Developer interactively generated a clean `android/serv5-upload-key.jks` (`2,728 bytes`, mode `0600`) using Android Studio's JBR `keytool` with RSA 2048-bit, validity `10,000` days, alias `upload`, and matching keystore/key password.
7. **Verified Certificate Identity:**
   - **Owner / Issuer:** `CN=Serv5, OU=IT, O=Serv5 Group, L=Mansoura, ST=Dakahlia, C=EG`
   - **Alias:** `upload` (`PrivateKeyEntry`)
   - **Algorithm:** `2048-bit RSA` (`SHA384withRSA`)
   - **Validity:** `Sun Dec 13 15:14:19 EET 2026` until `Thu Apr 30 16:14:19 EEST 2054`
   - **SHA-256 Fingerprint:** `EF:E7:7B:82:B2:57:F5:35:8A:AE:E8:AE:C2:2B:37:28:23:6C:A7:05:30:3B:B0:A2:A1:1E:14:A4:38:56:96:C2`
8. **`android/key.properties` Configuration:** Created locally (mode `0600`, `93 bytes`) with `storeFile=serv5-upload-key.jks`, `keyAlias=upload`, and matching `storePassword` / `keyPassword`.
9. **Git Security & Gradle Validation:**
   - Verified `android/.gitignore` ignores `key.properties`, `**/*.keystore`, and `**/*.jks` (`0` signing files tracked or staged).
   - Verified `android/app/build.gradle.kts` resolves `storeFile` relative to `android/` (`rootProject.file(...)`) and enforces its fail-closed release signing guard (no debug fallback).
   - Verified via `./gradlew :app:printBuildVariants :app:signingReport --offline` (`BUILD SUCCESSFUL`), confirming Gradle opened `android/serv5-upload-key.jks` under alias `upload` and matched the exact SHA-256 fingerprint.

#### Keystore Generation, Verification & `key.properties` Commands (Repeatable Reference)

```bash
# 1. Generate a new upload keystore interactively (never pass passwords on the CLI)
cd /Users/alimohamed/Desktop/projects/serv5-hub-app && \
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -genkeypair -v \
  -keystore android/serv5-upload-key.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias upload && \
chmod 600 android/serv5-upload-key.jks

# 2. Verify keystore opens cleanly and inspect non-secret certificate metadata
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -list -v \
  -keystore android/serv5-upload-key.jks \
  -alias upload

# 3. Create android/key.properties locally without echoing passwords to terminal or history
(
  umask 077
  printf "Enter keystore password: "
  read -rs STORE_PASS
  echo ""
  cat <<EOF > android/key.properties
storeFile=serv5-upload-key.jks
keyAlias=upload
storePassword=${STORE_PASS}
keyPassword=${STORE_PASS}
EOF
  unset STORE_PASS
  chmod 600 android/key.properties
)

# 4. Validate Gradle signing resolution without building an APK/AAB
cd android && \
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:printBuildVariants :app:signingReport --offline
```

> [!CAUTION]
> **Mandatory Off-Machine Backup:** Store a copy of `android/serv5-upload-key.jks`, the keystore/key password, alias (`upload`), and SHA-256 fingerprint in Serv5's official company password manager / encrypted vault outside this Mac **before** uploading to Google Play Console.

---

### 2.5 Android Release Build

#### Pre-Build Checks & Build Command

```bash
cd /Users/alimohamed/Desktop/projects/serv5-hub-app

# 1. Verify signing files exist with 0600 permissions and are gitignored
stat -f '%Sp %Lp %z %N' android/serv5-upload-key.jks android/key.properties
git check-ignore -v android/serv5-upload-key.jks android/key.properties

# 2. Static analysis
flutter analyze

# 3. Build signed release Android App Bundle (.aab)
flutter build appbundle --release
```

#### Verified Release Build Output (2026-12-13)

| Metric | Verified Value |
| :--- | :--- |
| **Build Result** | `SUCCESS` (`208.3s`, exit code `0`) |
| **Flutter Analyze** | `No issues found!` (`0` issues) |
| **Artifact Path** | `build/app/outputs/bundle/release/app-release.aab` |
| **File Size** | `67,248,131 bytes` (`64 MiB` / `67.2 MB`) |
| **File SHA-256** | `908e0aca7e226931b04758034847a5b43fb996164e496e8f38bc9592e0375237` |
| **Package ID** | `com.serv5group.serv5hub` |
| **Version Name / Code** | `1.0.0` / `2` (`minSdkVersion = 24`) |
| **`jarsigner -verify`** | `jar verified.` (exit code `0`) |
| **Signer Certificate SHA-256** | `EF:E7:7B:82:B2:57:F5:35:8A:AE:E8:AE:C2:2B:37:28:23:6C:A7:05:30:3B:B0:A2:A1:1E:14:A4:38:56:96:C2` (**Exact Match**) |

#### AAB Signature & Fingerprint Verification Commands

```bash
AAB="build/app/outputs/bundle/release/app-release.aab"

# 1. File size & file SHA-256 checksum
ls -lh "$AAB"
stat -f '%z bytes' "$AAB"
shasum -a 256 "$AAB"

# 2. Verify JAR signature integrity
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/jarsigner" -verify "$AAB"

# 3. Inspect signing certificate and compare SHA-256 fingerprint
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -printcert -jarfile "$AAB" \
  | grep -E "Owner:|Issuer:|Valid from:|SHA256:|Signature algorithm|Subject Public Key"
```

#### Build Warnings Observed (Non-Blocking)

1. **`firebase_core` KGP deprecation warning:** `firebase_core` applies the legacy Kotlin Gradle Plugin (relevant for future Flutter upgrades; non-blocking today).
2. **`CupertinoIcons` font warning:** Flutter reported `CupertinoIcons` referenced without being listed in `pubspec.yaml` (`MaterialIcons` was tree-shaken by `99.3%`). Visually inspect icons on a physical device.
3. **Java 8 source/target warnings:** Emitted by third-party plugin subprojects (e.g., `geolocator_android`); non-blocking.
4. **`jarsigner` self-signed / no-timestamp warnings:** Expected for standard Android upload keys signed with self-signed certificates.

---

### 2.6 Android Google Play Preparation

**Push Notifications Decision:** Firebase / FCM push notifications were intentionally **deferred** for v1.0.0. No `google-services.json` or Google Services Gradle plugin was added, and `NotificationService` is not wired into `main.dart`. In-app notifications continue functioning as designed.

#### Completed vs Pending for Google Play

- **Completed:**
  - Production `applicationId` (`com.serv5group.serv5hub`) and `namespace` configured.
  - Adaptive launcher icon (`mipmap-anydpi-v26`) and legacy icons ready.
  - Fresh company upload keystore (`android/serv5-upload-key.jks`) created, verified, and validated in Gradle.
  - Signed release `.aab` built and cryptographically verified (`jarsigner` + SHA-256 match).
- **Pending (Requires Company / Play Console Action):**
  - **Off-machine keystore backup:** Store `android/serv5-upload-key.jks` and credentials in Serv5's secure company vault.
  - **Physical-device release test:** Smoke-test login, GPS + Wi-Fi attendance check-in/out, requests, tasks, PDF export/share, legacy WebView, adaptive icon, and logout/token refresh.
  - **Play Console app record & Play App Signing:** Create app (`com.serv5group.serv5hub`) and enroll in Play App Signing upon first `.aab` upload.
  - **Internal Testing track:** Upload `app-release.aab` to Internal Testing, add internal tester email list, and verify install via Play Store.
  - **Store listing & visual assets:** App title (≤30 chars), short/full descriptions (`en` & `ar`), `512×512` hi-res icon (exportable from `assets/icons/serv5_icon.png`), `1024×500` feature graphic, and ≥2 phone screenshots.
  - **Privacy Policy URL:** Public HTTPS URL hosted by Serv5.
  - **Data Safety form:** Accurately declare location (precise/approximate for attendance), device IDs (app UUID / Android ID, Wi-Fi SSID/BSSID), account info, HTTPS encryption in transit, deletion policy, and any bundled Play Services/Firebase SDKs still present in `pubspec.yaml`.
  - **Content Rating & Target Audience:** Complete IARC questionnaire and declare employee/adult audience.
  - **App Access / Reviewer Credentials:** Provide a working demo account and testing steps for Google Play reviewers (including geofencing/attendance instructions).
  - **Production Release:** Promote verified build after Internal/Closed testing and Google Play review approval.

---

## 3. iOS Release Preparation

### 3.1 iOS Initial Inspection

Verified state of the iOS project in `/Users/alimohamed/Desktop/projects/serv5-hub-app/ios/`:

- **Project & Workspace:** `ios/Runner.xcodeproj` and `ios/Runner.xcworkspace` (workspace references both `Runner.xcodeproj` and `Pods/Pods.xcodeproj`).
- **CocoaPods Setup:** `ios/Podfile` (`use_frameworks!`, `flutter_install_all_ios_pods`, `Runner` + `RunnerTests` targets) and `ios/Podfile.lock` added in commit `b42e47a`. Note: `# platform :ios, '15.0'` is commented in `Podfile`, while `IPHONEOS_DEPLOYMENT_TARGET = 15.0` is set in `Runner.xcodeproj/project.pbxproj`.
- **Flutter iOS Config:**
  - `ios/Flutter/Debug.xcconfig` includes `Pods-Runner.debug.xcconfig` and `Generated.xcconfig`.
  - `ios/Flutter/Release.xcconfig` includes `Pods-Runner.release.xcconfig` and `Generated.xcconfig`.
  - `ios/Flutter/Generated.xcconfig` (auto-generated by Flutter, gitignored) currently contains `FLUTTER_BUILD_NAME=1.0.0` and `FLUTTER_BUILD_NUMBER=2`.
- **Initial Bundle Identifier:** Originally `com.example.serv5Hub` (and `com.example.serv5Hub.RunnerTests`) in initial commit `3f01eb1`.
- **Firebase iOS Config:** `GoogleService-Info.plist` is **absent** (verified via `find ios/ -name "*GoogleService*"`).

---

### 3.2 iOS Application Identity

Verified from `ios/Runner.xcodeproj/project.pbxproj` and `ios/Runner/Info.plist`:

| Setting | Verified Value | Where Configured |
| :--- | :--- | :--- |
| **Runner Bundle ID** | `com.serv5group.serv5hub` *(migrated from `com.example.serv5Hub` in `a598f20`)* | `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`) |
| **RunnerTests Bundle ID** | `com.serv5group.serv5hub.RunnerTests` *(migrated in `a598f20`)* | `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`) |
| **Display Name** | `Serv5 Hub` | `ios/Runner/Info.plist` (`CFBundleDisplayName`, `CFBundleName`) & `project.pbxproj` (`INFOPLIST_KEY_CFBundleDisplayName`) |
| **App Category** | `public.app-category.business` | `ios/Runner.xcodeproj/project.pbxproj` (`INFOPLIST_KEY_LSApplicationCategoryType`, commit `01f168a`) |
| **Development Team** | `C2Y84Q9T6Y` | `ios/Runner.xcodeproj/project.pbxproj` (`DEVELOPMENT_TEAM`, commit `01f168a`) |
| **Version (`MARKETING_VERSION` vs `FLUTTER_BUILD_NAME`)** | `1.0.0` in commit `01f168a` and `pubspec.yaml` (`FLUTTER_BUILD_NAME=1.0.0`); **uncommitted local Xcode diff currently sets `MARKETING_VERSION = 1.0.1`** in `project.pbxproj` | `project.pbxproj` & `Info.plist` (`CFBundleShortVersionString = $(FLUTTER_BUILD_NAME)`) |
| **Build Number** | `$(FLUTTER_BUILD_NUMBER)` for `Runner` (resolves to `2` from `pubspec.yaml` `1.0.0+2`; originally `1` when `pubspec.yaml` was `1.0.0+1`); `1` for `RunnerTests` | `project.pbxproj` (`CURRENT_PROJECT_VERSION`) & `Info.plist` (`CFBundleVersion = $(FLUTTER_BUILD_NUMBER)`) |
| **Localizations** | `en`, `ar` | `ios/Runner/Info.plist` (`CFBundleLocalizations`) |
| **Location Usage String** | `"Your location is used to verify attendance check-in and check-out."` | `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription`, commit `4e57a8e`) |

> [!WARNING]
> **Version Alignment Note:** `ios/Runner/Info.plist` uses `$(FLUTTER_BUILD_NAME)` (`1.0.0` from `pubspec.yaml`), while the uncommitted local diff in `project.pbxproj` sets `MARKETING_VERSION = 1.0.1`. Align `pubspec.yaml` and Xcode's `MARKETING_VERSION` before the next iOS archive so both report the exact same version.

#### Key iOS Identity & Signing Concepts

- **Bundle Identifier:** Unique reverse-DNS app ID (`com.serv5group.serv5hub`) registered in Apple Developer Portal and App Store Connect.
- **Display Name:** Human-readable name under the home screen icon (`Serv5 Hub`).
- **Version (`CFBundleShortVersionString` / `MARKETING_VERSION`):** User-facing release version (e.g., `1.0.0`).
- **Build Number (`CFBundleVersion` / `CURRENT_PROJECT_VERSION`):** Monotonically increasing build identifier within a version (e.g., `1`, `2`) required by App Store Connect for each upload.
- **Team:** Apple Developer Program organization/team ID (`C2Y84Q9T6Y`) owning certificates, identifiers, and App Store Connect apps.
- **Signing Certificate:** Cryptographic identity issued by Apple (Development or Apple Distribution) stored in macOS Keychain.
- **Provisioning Profile:** Apple-signed file tying together an App ID, Signing Certificate(s), capabilities, and (for dev/ad-hoc) test devices.

---

### 3.3 Apple Developer & App Store Connect

- **Verified in Repository:**
  - Xcode Team ID `C2Y84Q9T6Y` is set on all `Runner` build configurations (`Debug`, `Release`, `Profile`) in `ios/Runner.xcodeproj/project.pbxproj`.
  - Bundle ID `com.serv5group.serv5hub` and app category `public.app-category.business` are configured.
  - `RunnerTests` uses `CODE_SIGN_STYLE = Automatic`; `Runner` sets `"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "iPhone Developer"` at project level (Xcode automatic signing manages distribution signing during Archive/Distribute).
- **Manual / External Portal Steps (Performed outside repo — exact live portal state is Not verified from local files):**
  - Company Apple Developer Program account availability: **Not verified** from repo (inferred from Team ID `C2Y84Q9T6Y` present in `project.pbxproj`).
  - Bundle ID `com.serv5group.serv5hub` registration in Apple Developer Portal: **Not verified** from repo.
  - App Store Connect app record creation, metadata, and category setup: **Not verified** from repo.
  - Xcode Archive creation, distribution upload, and TestFlight configuration: Developer reported encountering `IDEDistribution.DistributionAppRecordProviderError error 0` during distribution and a TestFlight message `"this beta isn't accepting any new testers right now"` (exact current portal state: **Not verified**).

#### Apple Ecosystem Concepts

- **Apple Developer Account:** Membership portal (`developer.apple.com`) managing Teams, Certificates, Identifiers, Devices, and Provisioning Profiles.
- **App Store Connect:** Publishing portal (`appstoreconnect.apple.com`) managing app records, builds, TestFlight, pricing, privacy forms, and App Review.
- **Certificates:** Developer/Distribution signing identities issued by Apple CA.
- **Identifiers:** Registered App IDs (e.g., `com.serv5group.serv5hub`) and their enabled capabilities.
- **Profiles:** Provisioning profiles authorizing a specific build to run on devices or upload to App Store Connect.
- **TestFlight:** Apple's beta distribution service inside App Store Connect for Internal and External testers.

---

### 3.4 iOS Files and Configuration

| File Path | Changed During iOS Prep? | What Changed & Why | Still Present? |
| :--- | :--- | :--- | :--- |
| `ios/Runner.xcodeproj/project.pbxproj` | **Yes** (commits `b42e47a`, `a598f20`, `01f168a` + uncommitted local Xcode diff) | Migrated Bundle ID to `com.serv5group.serv5hub` (`a598f20`); added `DEVELOPMENT_TEAM = C2Y84Q9T6Y`, display name, business category, `objectVersion = 60`, `MARKETING_VERSION = 1.0.0` (`01f168a`); uncommitted local diff sets `MARKETING_VERSION = 1.0.1` and updates `[CP] Embed Pods Frameworks` / `FlutterGeneratedPluginSwiftPackage` reference. *Untouched during Android workflow.* | **Yes** |
| `ios/Runner/Info.plist` | **Pre-existing** (commits `3f01eb1`, `4e57a8e`) | Defines `CFBundleDisplayName` (`Serv5 Hub`), `CFBundleLocalizations` (`en`, `ar`), `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)`, and `NSLocationWhenInUseUsageDescription`. Not modified during recent Android or Xcode signing commits. | **Yes** |
| `ios/Podfile` & `ios/Podfile.lock` | **Pre-existing** (commit `b42e47a`) | Standard Flutter CocoaPods integration (`use_frameworks!`, `flutter_install_all_ios_pods`). | **Yes** |
| `ios/Runner.xcworkspace/contents.xcworkspacedata` | **Pre-existing** (commit `b42e47a`) | Links `Runner.xcodeproj` and `Pods/Pods.xcodeproj` for workspace builds. | **Yes** |
| `ios/Flutter/Debug.xcconfig` & `Release.xcconfig` | **Pre-existing** (commit `b42e47a`) | Added `#include? "Pods/Target Support Files/Pods-Runner/Pods-Runner.*.xcconfig"` alongside `#include "Generated.xcconfig"`. | **Yes** |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/*` | **Pre-existing** (commit `b42e47a`) | Generated iOS app icon PNGs from `assets/icons/serv5_icon.png` (`remove_alpha: true`). | **Yes** |
| `ios/Runner/GoogleService-Info.plist` | **Not present** | Firebase push notifications are deferred; file does not exist in `ios/`. | **No (Absent)** |

---

### 3.5 iOS Build and Distribution

#### Flutter iOS Preparation Commands

```bash
cd /Users/alimohamed/Desktop/projects/serv5-hub-app

# 1. Fetch Dart packages and regenerate ios/Flutter/Generated.xcconfig
flutter pub get

# 2. Install/update CocoaPods dependencies
cd ios && pod install && cd ..

# 3. Optional CLI release IPA build (alternative to archiving manually in Xcode)
flutter build ipa --release
```

#### Xcode Archive & Distribution Workflow

1. Open `ios/Runner.xcworkspace` in Xcode (**never** `Runner.xcodeproj`, or CocoaPods linkage will fail).
2. Select the **Runner** target in the project navigator.
3. Open **Signing & Capabilities** and confirm **Automatically manage signing** is enabled with Team `C2Y84Q9T6Y`.
4. Verify **Bundle Identifier** is `com.serv5group.serv5hub`.
5. Verify **Version** and **Build** in **General** match `pubspec.yaml` (`1.0.0` / `2` or next incremented build number).
6. Select **Any iOS Device (arm64)** (or a connected physical iPhone) as the build destination.
7. Run **Product → Archive**.
8. In **Xcode Organizer**, select the new archive and click **Validate App** to catch signing/entitlement/metadata issues before upload.
9. Click **Distribute App → App Store Connect → Upload**.
10. Wait for Apple processing in **App Store Connect → TestFlight** (and answer Export Compliance if prompted).
11. Assign the processed build to **Internal** and/or **External** TestFlight tester groups.
12. Test on physical iOS devices via the TestFlight app.
13. When ready for public launch, attach the verified build in **App Store Connect → App Store**, complete metadata/privacy/review credentials, and click **Submit for Review**.

#### Previously Encountered iOS Distribution & TestFlight Issues

1. **`IDEDistribution.DistributionAppRecordProviderError error 0`**
   - **Status:** Root cause was **not conclusively identified** (Not verified).
   - **Typical areas to check:** Xcode Apple ID session expiry (re-authenticate in **Xcode → Settings → Accounts**), mismatch between `PRODUCT_BUNDLE_IDENTIFIER` (`com.serv5group.serv5hub`) and the App Store Connect app record, insufficient App Store Connect role permissions (App Manager / Admin required), or network/proxy interference during Organizer upload.
2. **TestFlight message: `"this beta isn't accepting any new testers right now"`**
   - **Status:** Root cause is **Not verified** (external App Store Connect state cannot be inspected from the repository).
   - **Possible causes & checks:**
     - External testing public link is disabled, expired, or reached its tester limit.
     - No active/approved build is currently assigned to the External Testing group (or the build expired after 90 days).
     - External Beta App Review has not yet approved the build.
     - Tester needs to be added to an **Internal Testing** group (which does not require Beta App Review) instead of using a public link.

---

### 3.6 iOS Remaining Tasks

- **Completed (Verified in Repo):** Bundle ID (`com.serv5group.serv5hub`), Display Name (`Serv5 Hub`), Team ID (`C2Y84Q9T6Y`), CocoaPods setup, iOS app icons, location usage description, bilingual (`en`/`ar`) localization config.
- **Needs Verification (External / Local Xcode):**
  - Confirm Apple Distribution certificate and App Store provisioning profile health in Xcode / Apple Developer Portal.
  - Reconcile uncommitted `MARKETING_VERSION = 1.0.1` in `project.pbxproj` vs `version: 1.0.0+2` in `pubspec.yaml`.
  - Confirm active App Store Connect app record and TestFlight group/build assignment to resolve `"this beta isn't accepting any new testers right now"`.
- **Incomplete / Pending:**
  - App Store Connect **App Privacy** questionnaire and public HTTPS **Privacy Policy URL**.
  - App Store screenshots (required iPhone 6.9"/6.5" sizes, plus iPad if supported), descriptions (`en` & `ar`), keywords, and support URL.
  - App Review demo credentials and attendance/location testing notes.
  - Final physical-device testing via TestFlight.
  - Future only (deferred): iOS `GoogleService-Info.plist` and APNs key setup if FCM push notifications are enabled in a later release.

---

## 4. Complete Changed Files Inventory

### Android Files (Release Preparation & Signing Reset)

| File Path | Action | Purpose | Platform |
| :--- | :--- | :--- | :--- |
| `android/app/build.gradle.kts` | Modified | Set `namespace` & `applicationId` to `com.serv5group.serv5hub`; removed placeholder TODO (existing fail-closed signing guard preserved) | Android |
| `android/app/src/main/kotlin/com/example/serv5_hub/MainActivity.kt` | Moved (Deleted at old path) | Replaced by `com/serv5group/serv5hub/MainActivity.kt`; old `com/example/` directory removed | Android |
| `android/app/src/main/kotlin/com/serv5group/serv5hub/MainActivity.kt` | Added (Moved) | Updated `package com.serv5group.serv5hub`; class implementation preserved | Android |
| `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` | Added | Android 8+ adaptive launcher icon XML | Android |
| `android/app/src/main/res/values/colors.xml` | Added | Defines `#FFFFFF` `ic_launcher_background` color | Android |
| `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_foreground.png` | Added (5 files) | Safe-zone-scaled `108dp` adaptive foreground PNGs (`108px`–`432px`) from `assets/icons/serv5_icon.png` | Android |
| `android/serv5-upload-key.jks` | Added (Local, gitignored, `0600`) | Fresh RSA 2048-bit upload keystore (alias `upload`, validity 10,000 days) | Android |
| `android/key.properties` | Recreated (Local, gitignored, `0600`) | Active Gradle release signing properties referencing `serv5-upload-key.jks` & `upload` | Android |
| `android/upload-keystore.jks` | Deleted (Old project file) | Removed old keystore of unknown origin during clean signing reset | Android |
| `/Users/alimohamed/.serv5-hub-signing-backup-20261213/` | Created then Deleted (External backup) | Temporary external backup of old `upload-keystore.jks`, old `key.properties`, and first unverified `serv5-upload-key.jks`; deleted at developer's explicit request | Android |
| `build/app/outputs/bundle/release/app-release.aab` | Generated (Local, gitignored) | Signed release Android App Bundle (`67,248,131 bytes`, verified) | Android |

### iOS & Shared Files

| File Path | Action | Purpose | Platform |
| :--- | :--- | :--- | :--- |
| `ios/Runner.xcodeproj/project.pbxproj` | Modified (Commits `b42e47a`, `a598f20`, `01f168a` + pre-existing uncommitted diff) | Bundle ID `com.serv5group.serv5hub`, Team `C2Y84Q9T6Y`, display name, business category, and uncommitted `MARKETING_VERSION = 1.0.1` bump *(untouched by Android workflow)* | iOS |
| `ios/Podfile` & `ios/Podfile.lock` | Added (Pre-existing commit `b42e47a`) | CocoaPods configuration and lockfile | iOS |
| `ios/Flutter/Debug.xcconfig` & `Release.xcconfig` | Modified (Pre-existing commit `b42e47a`) | Added CocoaPods `.xcconfig` includes | iOS |
| `ios/Runner.xcworkspace/contents.xcworkspacedata` | Modified (Pre-existing commit `b42e47a`) | Added `Pods/Pods.xcodeproj` reference | iOS |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/*` | Modified/Added (Pre-existing commit `b42e47a`) | Official Serv5 iOS app icons | iOS |
| `pubspec.yaml` | Modified (Pre-existing uncommitted diff) | Version bumped `1.0.0+1` → `1.0.0+2` *(untouched by Android workflow)* | Shared |
| `AGENTS.md` | Modified | Updated Android application ID documentation to `com.serv5group.serv5hub` | Shared |
| `docs/release/ANDROID_IOS_RELEASE_GUIDE.md` | Added | This technical release preparation reference document | Shared |

---

## 5. Repeatable Release Checklists

### 5.1 Android Release Checklist

| # | Step | Status (v1.0.0+2) |
| :--- | :--- | :--- |
| 1 | Inspect `git status`, `applicationId`, `namespace`, and `MainActivity.kt` (`com.serv5group.serv5hub`) | **Completed** |
| 2 | Verify `android/serv5-upload-key.jks` and `android/key.properties` exist (`0600`) and are ignored by Git | **Completed** |
| 3 | Confirm off-machine encrypted backup of `android/serv5-upload-key.jks` and credentials in company vault | **Pending** |
| 4 | Validate Gradle signing resolution (`./gradlew :app:printBuildVariants :app:signingReport --offline`) | **Completed** |
| 5 | Run static analysis (`flutter analyze`) — 0 issues | **Completed** |
| 6 | Increment `version` (`x.y.z+N`) in `pubspec.yaml` for each new release | **Completed** (`1.0.0+2`) |
| 7 | Build signed AAB (`flutter build appbundle --release`) | **Completed** |
| 8 | Verify AAB signature (`jarsigner -verify`) and certificate SHA-256 match | **Completed** |
| 9 | Smoke-test release build on a physical Android device (login, GPS/Wi-Fi attendance, requests, tasks, PDF share, WebView, adaptive icon, logout) | **Pending** |
| 10 | Upload `.aab` to Google Play Console → **Internal Testing** and enroll in Play App Signing | **Pending** |
| 11 | Complete Store Listing, Privacy Policy URL, Data Safety, Content Rating, and App Access test credentials | **Pending** |
| 12 | Promote tested release to Closed Testing / Production | **Pending** |
| 13 | Configure Firebase / FCM push notifications (`google-services.json`, plugin, `NotificationService`) | **Not applicable** *(deferred from v1.0.0)* |

### 5.2 iOS Release Checklist

| # | Step | Status (v1.0.0) |
| :--- | :--- | :--- |
| 1 | Run `flutter pub get` and `cd ios && pod install` | **Needs verification** *(re-run before next archive)* |
| 2 | Open `ios/Runner.xcworkspace` in Xcode and verify Bundle ID (`com.serv5group.serv5hub`) and Team (`C2Y84Q9T6Y`) | **Completed** *(in `project.pbxproj`)* |
| 3 | Align `MARKETING_VERSION` in Xcode (`1.0.1` uncommitted) with `pubspec.yaml` (`1.0.0+2`) | **Pending** |
| 4 | Verify Apple Distribution signing certificate & provisioning profile in Xcode | **Needs verification** |
| 5 | Select **Any iOS Device (arm64)** and run **Product → Archive** | **Needs verification** |
| 6 | Run **Validate App** in Xcode Organizer | **Needs verification** |
| 7 | Upload Archive to App Store Connect (confirm `DistributionAppRecordProviderError error 0` is resolved) | **Pending** |
| 8 | Assign processed build in TestFlight and verify tester access (resolve `"this beta isn't accepting any new testers right now"`) | **Pending** |
| 9 | Perform full physical-device testing via TestFlight | **Pending** |
| 10 | Complete App Store Connect Privacy Policy URL, App Privacy form, screenshots, metadata, and review credentials, then submit for App Review | **Pending** |
| 11 | Configure iOS `GoogleService-Info.plist` & APNs push notifications | **Not applicable** *(deferred from v1.0.0)* |

---

## 6. Troubleshooting Reference

| Issue | Symptom | Known Cause | Resolution / Workaround | Verification |
| :--- | :--- | :--- | :--- | :--- |
| **Keystore password verification failure** | `keytool -list` failed with `keystore password was incorrect` on first generated `serv5-upload-key.jks` | Confirmed password mismatch at creation time (e.g., mistyped password or mismatched store/key password) | Performed clean reset; generated fresh `android/serv5-upload-key.jks` interactively and pressed **Enter** to reuse keystore password for key password | `keytool -list -v -keystore android/serv5-upload-key.jks -alias upload` succeeded |
| **Interactive `keytool` in non-TTY shell** | Agent terminal cannot accept masked interactive password entry safely | Confirmed non-interactive agent execution environment | Run `keytool -genkeypair` and `keytool -list -v` directly in local macOS Terminal; never pass passwords in CLI args or chat | Keystore created cleanly with mode `0600` |
| **Local `key.properties` creation without history leak** | Risk of passwords leaking into zsh history or terminal scrollback | Confirmed shell history behavior | Use `umask 077` + `read -rs` subshell heredoc to write `android/key.properties` silently and `chmod 600` | `stat -f '%Lp' android/key.properties` returns `600`; `:app:signingReport` opens keystore |
| **Gradle cannot find Java when running `./gradlew` directly** | `Unable to locate a Java Runtime` | Confirmed macOS system `PATH` lacked `JAVA_HOME`; JDK is bundled in Android Studio | Prefix Gradle calls with `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"` | `./gradlew :app:signingReport --offline` → `BUILD SUCCESSFUL` |
| **`HTTP_PROXY` set without `NO_PROXY`** | `flutter test` failed with `WebSocketException ... HTTP status code: 403` to `127.0.0.1`; `flutter doctor -v` showed TLS handshake failures | Confirmed `HTTP_PROXY` routing loopback/HTTPS traffic through local proxy without `NO_PROXY` | Run `NO_PROXY=localhost,127.0.0.1 flutter test` for local tests; adjust proxy/CA certs if Gradle needs uncached remote downloads | `NO_PROXY=localhost,127.0.0.1 flutter test` launched all tests cleanly |
| **Git secret protection** | Risk of accidentally committing `.jks` or `key.properties` | Confirmed standard repo hygiene requirement | Keep `key.properties`, `**/*.keystore`, `**/*.jks` in `android/.gitignore` | `git check-ignore -v android/serv5-upload-key.jks android/key.properties` & `git ls-files` (`0` matches) |
| **Flutter build warnings (`firebase_core` KGP, `CupertinoIcons`, Java 8)** | Warnings printed during `flutter build appbundle --release` | Confirmed plugin-level deprecations (`firebase_core` KGP, `geolocator_android` Java 8) and unbundled `CupertinoIcons` font reference | Non-blocking for v1.0.0; track plugin upgrades for future Flutter versions and inspect icons on device | `flutter analyze` (`0` issues) and `app-release.aab` built cleanly |
| **CocoaPods / Xcode project warnings** | `Pods` script phase warnings (`[CP] Embed Pods Frameworks` missing input/output paths) or `platform :ios` commented in `Podfile` | Observed in `project.pbxproj` diff & `Podfile` | Always open `ios/Runner.xcworkspace`, run `pod install` after plugin changes, and keep `IPHONEOS_DEPLOYMENT_TARGET = 15.0` aligned | `cd ios && pod install` completes without errors |
| **Xcode distribution error** | `IDEDistribution.DistributionAppRecordProviderError error 0` during Archive distribution | **Not conclusively identified** | Re-authenticate Apple ID in Xcode Settings → Accounts, confirm `com.serv5group.serv5hub` exists in App Store Connect under Team `C2Y84Q9T6Y`, check account role permissions, and check proxy/network | **Validate App** & **Upload** succeed in Xcode Organizer |
| **TestFlight tester access error** | `"this beta isn't accepting any new testers right now"` | **Not conclusively identified** (external App Store Connect state) | Check TestFlight group build assignment, External Beta App Review status, public link toggle/limit, or invite via Internal Testing group | Invited tester installs Serv5 Hub via TestFlight app |
| **`jarsigner -verify -strict` exit code on AAB** | Reports self-signed certificate chain error under `-strict` | Confirmed normal behavior for self-signed Android upload certificates | Run standard `jarsigner -verify <aab>` (returns `jar verified.`) + `keytool -printcert -jarfile <aab>` to match exact SHA-256 fingerprint | `jar verified.` (exit `0`) + exact SHA-256 match |

---

## 7. Final Project Status

| Area | Status | Notes |
| :--- | :--- | :--- |
| **Android Identity** | **Completed** | `applicationId`, `namespace`, and `MainActivity` migrated to `com.serv5group.serv5hub` |
| **Android Launcher Icon** | **Completed** | Adaptive icon (`mipmap-anydpi-v26`) + 5 foreground densities added; legacy icons preserved |
| **Android Signing** | **Completed** *(backup pending)* | Fresh `android/serv5-upload-key.jks` (`upload`, RSA 2048) + `android/key.properties` (`0600`, gitignored), validated via Gradle `signingReport`. Back up keystore externally to company vault. |
| **Android Signed AAB** | **Completed** | `build/app/outputs/bundle/release/app-release.aab` (`67,248,131 bytes`, `1.0.0+2`, `jarsigner` verified, SHA-256 exact match). Physical-device test pending. |
| **Google Play Internal Testing** | **Pending** | App record creation, Play App Signing enrollment, `.aab` upload, and tester list setup |
| **Google Play Production** | **Pending** | Store listing, graphics, Privacy Policy, Data Safety, Content Rating, reviewer credentials, and review |
| **iOS Bundle Identity** | **Completed** *(version align pending)* | `com.serv5group.serv5hub` (`Runner`) & `com.serv5group.serv5hub.RunnerTests` configured; reconcile uncommitted `MARKETING_VERSION = 1.0.1` vs `pubspec.yaml` `1.0.0+2` |
| **iOS Xcode Signing** | **Needs verification** | `DEVELOPMENT_TEAM = C2Y84Q9T6Y` present in `project.pbxproj`; live Apple Developer Portal certificates/profiles not verified from repo |
| **iOS Archive** | **Needs verification** | Archive/upload previously hit `IDEDistribution.DistributionAppRecordProviderError error 0`; re-verify in Xcode Organizer |
| **TestFlight** | **Pending / Blocked** | Previously showed `"this beta isn't accepting any new testers right now"`; requires App Store Connect verification |
| **App Store Submission** | **Pending** | Requires verified TestFlight build, screenshots, metadata, App Privacy, Privacy Policy URL, and App Review submission |
