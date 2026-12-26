import 'package:flutter/foundation.dart';

/// Supported build environments for FAS Inventory Management.
enum AppEnvironment {
  staging,
  production,
}

/// Centralized runtime configuration.
///
/// Configure at build/run time using `--dart-define`:
/// - `FAS_ENV`: `staging` (default) or `production`
/// - `FAS_BASE_URL`: full `http://` or `https://` URL for the FAS web app
/// - `FAS_ALLOW_INSECURE_HTTP`: `true` only if an explicit HTTP override is intended
class AppConfig {
  AppConfig._();

  static const String appDisplayName = 'FAS Inventory Management';
  static const String companyName = 'Relunex Technologies';
  static const String bundleId = 'com.relunex.fasinventory';

  static const String defaultStagingUrl = 'http://103.180.236.241:8080/';
  static const String defaultProductionPlaceholderUrl =
      'https://fas.relunex.example.com/';

  static const String _envDefine = String.fromEnvironment(
    'FAS_ENV',
    defaultValue: 'staging',
  );

  static const String _baseUrlDefine = String.fromEnvironment(
    'FAS_BASE_URL',
    defaultValue: '',
  );

  static AppEnvironment get environment {
    final normalized = _envDefine.trim().toLowerCase();
    if (normalized == 'production' || normalized == 'prod') {
      return AppEnvironment.production;
    }
    return AppEnvironment.staging;
  }

  static String get environmentLabel =>
      environment == AppEnvironment.production ? 'Production' : 'Staging';

  static String get rawBaseUrl {
    final custom = _baseUrlDefine.trim();
    if (custom.isNotEmpty) {
      return custom;
    }
    return environment == AppEnvironment.production
        ? defaultProductionPlaceholderUrl
        : defaultStagingUrl;
  }

  static Uri get baseUri {
    final parsed = Uri.tryParse(rawBaseUrl);
    if (parsed != null &&
        parsed.hasScheme &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        parsed.host.isNotEmpty) {
      return parsed;
    }
    return Uri.parse(defaultStagingUrl);
  }

  static bool get isHttpsContext => baseUri.scheme.toLowerCase() == 'https';

  static bool get isProductionPlaceholder =>
      environment == AppEnvironment.production &&
      baseUri.host.toLowerCase() == 'fas.relunex.example.com';

  static bool get isDebugBuild => kDebugMode;

  /// Supported receipt/inventory upload formats enforced by the FAS backend.
  static const List<String> supportedReceiptExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  /// Hosts that must stay inside the primary WebView (app host + Firebase/Google Auth).
  static Set<String> get inAppHosts {
    final hosts = <String>{
      'accounts.google.com',
      'apis.google.com',
      'identitytoolkit.googleapis.com',
      'securetoken.googleapis.com',
    };
    final baseHost = baseUri.host.toLowerCase();
    if (baseHost.isNotEmpty) {
      hosts.add(baseHost);
    }
    return hosts;
  }

  static const List<String> inAppHostSuffixes = <String>[
    '.firebaseapp.com',
    '.web.app',
    '.googleapis.com',
    '.gstatic.com',
  ];

  static const Set<String> externalSystemSchemes = <String>{
    'tel',
    'mailto',
    'sms',
    'facetime',
    'whatsapp',
  };

  /// File extensions treated as downloadable documents/reports when navigated directly.
  static const Set<String> downloadableExtensions = <String>{
    'pdf',
    'csv',
    'xlsx',
    'xls',
    'doc',
    'docx',
    'zip',
  };
}
