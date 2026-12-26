# FAS Inventory Management — Flutter iOS App

Flutter & Dart WebView container for **FAS Inventory Management** (**Relunex Technologies**).

## 1. Environments & Configurable URLs

Base URLs are injected at build/run time via `--dart-define` without modifying source code:

* **Staging (default):**
  ```bash
  flutter run \
    --dart-define=FAS_ENV=staging \
    --dart-define=FAS_BASE_URL=http://103.180.236.241:8080/
  ```
* **Production (HTTPS required):**
  ```bash
  flutter build ipa --release \
    --dart-define=FAS_ENV=production \
    --dart-define=FAS_BASE_URL=https://your-production-domain.com/
  ```

## 2. HTTPS & Camera Prerequisites

* **Staging (`http://103.180.236.241:8080/`):**
  * `ios/Runner/Info.plist` includes a scoped App Transport Security (`NSExceptionDomains`) exception **only** for `103.180.236.241` so staging can load over HTTP.
  * Standard HTML `<input type="file">` photo/camera/document selection works inside `WKWebView` with `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`.
  * **Important:** iOS WebKit blocks `navigator.mediaDevices.getUserMedia()` (live in-page camera streaming) on non-HTTPS origins.
* **Production (`https://...`):**
  * Deploy the Flask backend behind Nginx + valid TLS (`https://`) before enabling live `getUserMedia` camera capture or submitting to App Store Review.
  * Remove the staging `103.180.236.241` `NSExceptionDomains` block from `ios/Runner/Info.plist` (or use a release plist/build phase) before App Store submission.

## 3. Local Validation (Linux)

```bash
flutter pub get
flutter analyze
flutter test
```

## 4. Cloud iOS Builds via GitHub Actions (macOS Runner)

The workflow at `.github/workflows/ios-build.yml` runs on `ubuntu-latest` (`flutter analyze` + `flutter test`) followed by `macos-latest`:

* **Without signing secrets:** Produces `build/ios/FASInventoryManagement-unsigned.ipa` (useful for build verification; must be signed before installing on a physical device).
* **With signing secrets:** Runs `flutter build ipa --release` and uploads the signed `.ipa` artifact.

Required GitHub Repository Secrets for signed `.ipa` builds:
1. `IOS_CERT_P12_BASE64`: Base64-encoded Apple Distribution / Development `.p12` certificate
2. `IOS_CERT_PASSWORD`: Password for the `.p12` certificate
3. `IOS_PROVISION_PROFILE_BASE64`: Base64-encoded `.mobileprovision` profile matching `com.relunex.fasinventory`
4. `IOS_EXPORT_OPTIONS_PLIST_BASE64` *(optional)*: Base64-encoded `ExportOptions.plist` (`ad-hoc`, `development`, or `app-store-connect`)

## 5. Installing on a Physical iPhone

* **Signed Ad-Hoc / Development `.ipa`:**
  * Install via Xcode (*Window → Devices and Simulators*), Apple Configurator, or `ios-deploy` on macOS, or an OTA manifest.
  * On the iPhone, enable **Developer Mode** (*Settings → Privacy & Security → Developer Mode*) if using Development signing.
* **TestFlight (Recommended for Team / Multi-iPhone Rollout):**
  1. Upload the App-Store-signed `.ipa` to App Store Connect (via Xcode Organizer or `xcrun altool` / Transporter).
  2. Add internal/external testers in App Store Connect → TestFlight.
  3. Testers install via the Apple **TestFlight** app on iPhone.

## 6. App Store Preparation Checklist

1. Serve the FAS web app over **HTTPS** (`https://...`) and pass `--dart-define=FAS_ENV=production --dart-define=FAS_BASE_URL=https://...`.
2. Remove the `103.180.236.241` HTTP exception from `ios/Runner/Info.plist` for App Store builds.
3. Increment `version:` (`1.0.0+1`) in `pubspec.yaml` or `--build-number` in GitHub Actions.
4. Provide demo credentials covering the FAS roles for App Review.
5. Verify camera and photo library usage strings in `ios/Runner/Info.plist`.
