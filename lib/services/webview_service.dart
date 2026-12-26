import '../config/app_config.dart';

/// Routing decision for a WebView navigation request.
enum NavigationActionType {
  allowInWebView,
  openInAppBrowser,
  openExternalSystem,
  block,
}

class NavigationPolicyResult {
  const NavigationPolicyResult({
    required this.action,
    required this.uri,
  });

  final NavigationActionType action;
  final Uri? uri;
}

/// Evaluates whether a URL stays inside the FAS WebView or delegates externally.
class WebViewService {
  const WebViewService._();

  static NavigationPolicyResult evaluateNavigation({
    required String rawUrl,
    required bool isMainFrame,
  }) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme.isEmpty) {
      return const NavigationPolicyResult(
        action: NavigationActionType.block,
        uri: null,
      );
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'about' || scheme == 'blob' || scheme == 'data') {
      return NavigationPolicyResult(
        action: NavigationActionType.allowInWebView,
        uri: uri,
      );
    }

    if (AppConfig.externalSystemSchemes.contains(scheme)) {
      return NavigationPolicyResult(
        action: NavigationActionType.openExternalSystem,
        uri: uri,
      );
    }

    if (scheme != 'http' && scheme != 'https') {
      return NavigationPolicyResult(
        action: NavigationActionType.openExternalSystem,
        uri: uri,
      );
    }

    if (isInAppHost(uri)) {
      return NavigationPolicyResult(
        action: NavigationActionType.allowInWebView,
        uri: uri,
      );
    }

    // Keep sub-frame API/auth embeds inside WebView; open external main-frame links in-app browser.
    if (isMainFrame) {
      return NavigationPolicyResult(
        action: NavigationActionType.openInAppBrowser,
        uri: uri,
      );
    }

    return NavigationPolicyResult(
      action: NavigationActionType.allowInWebView,
      uri: uri,
    );
  }

  static bool isInAppHost(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host.isEmpty) {
      return false;
    }
    if (AppConfig.inAppHosts.contains(host)) {
      return true;
    }
    for (final suffix in AppConfig.inAppHostSuffixes) {
      final bareDomain = suffix.startsWith('.') ? suffix.substring(1) : suffix;
      if (host == bareDomain || host.endsWith(suffix)) {
        return true;
      }
    }
    return false;
  }

  /// Identifies direct downloadable documents (packing slips, CSV/Excel/PDF reports).
  static bool isDownloadableDocumentUrl(Uri uri) {
    if (!isInAppHost(uri)) {
      return false;
    }
    final path = uri.path.toLowerCase();
    final lastDot = path.lastIndexOf('.');
    if (lastDot != -1 && lastDot < path.length - 1) {
      final ext = path.substring(lastDot + 1);
      if (AppConfig.downloadableExtensions.contains(ext)) {
        return true;
      }
    }
    final queryDownload = uri.queryParameters['download']?.toLowerCase();
    return queryDownload == '1' || queryDownload == 'true';
  }

  /// Distinguishes benign cancelled navigations (redirects, splash meta-refresh,
  /// download handoffs) from real network failures.
  static bool isIgnorableWebError({
    required int errorCode,
    required String description,
  }) {
    // iOS NSURLErrorCancelled (-999) & WebKitErrorFrameLoadInterruptedByPolicyChange (102)
    if (errorCode == -999 || errorCode == 102) {
      return true;
    }
    final lower = description.toLowerCase();
    return lower.contains('nsurlerrorcancelled') ||
        lower.contains('frame load interrupted') ||
        lower.contains('err_aborted');
  }

  static String friendlyErrorMessage({
    required int errorCode,
    required String description,
  }) {
    final lower = description.toLowerCase();
    if (errorCode == -1009 ||
        errorCode == -1005 ||
        lower.contains('internet') ||
        lower.contains('offline') ||
        lower.contains('network connection was lost')) {
      return 'No internet connection detected. Please check Wi-Fi or mobile data and try again.';
    }
    if (errorCode == -1001 || lower.contains('timed out')) {
      return 'The FAS server took too long to respond. Please check your connection and retry.';
    }
    if (errorCode == -1003 ||
        errorCode == -1004 ||
        lower.contains('cannot find host') ||
        lower.contains('could not connect') ||
        lower.contains('name not resolved')) {
      return 'Unable to reach the FAS server. Ensure the server is online and try again.';
    }
    if (errorCode == -1022 ||
        errorCode == -1200 ||
        errorCode == -1202 ||
        lower.contains('app transport security') ||
        lower.contains('ssl') ||
        lower.contains('tls') ||
        lower.contains('certificate')) {
      return 'Secure connection (HTTPS / ATS) failed. Use HTTPS for production builds or verify server TLS configuration.';
    }
    return description.isNotEmpty
        ? description
        : 'An unexpected error occurred while loading the application.';
  }
}
