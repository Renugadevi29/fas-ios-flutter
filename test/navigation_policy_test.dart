import 'package:flutter_test/flutter_test.dart';

import 'package:fas_inventory_management/services/webview_service.dart';

void main() {
  group('WebViewService navigation policy', () {
    test('keeps FAS staging origin and paths inside WebView', () {
      final result = WebViewService.evaluateNavigation(
        rawUrl: 'http://103.180.236.241:8080/login',
        isMainFrame: true,
      );
      expect(result.action, NavigationActionType.allowInWebView);
    });

    test('keeps Firebase and Google auth hosts inside WebView', () {
      for (final url in <String>[
        'https://accounts.google.com/o/oauth2/auth',
        'https://fas-prod.firebaseapp.com/__/auth/handler',
        'https://identitytoolkit.googleapis.com/v1/accounts',
      ]) {
        final result = WebViewService.evaluateNavigation(
          rawUrl: url,
          isMainFrame: true,
        );
        expect(result.action, NavigationActionType.allowInWebView);
      }
    });

    test('routes external main-frame links to in-app browser', () {
      final result = WebViewService.evaluateNavigation(
        rawUrl: 'https://example.com/help',
        isMainFrame: true,
      );
      expect(result.action, NavigationActionType.openInAppBrowser);
    });

    test('routes tel and mailto schemes to external system apps', () {
      expect(
        WebViewService.evaluateNavigation(
          rawUrl: 'tel:+919876543210',
          isMainFrame: true,
        ).action,
        NavigationActionType.openExternalSystem,
      );
      expect(
        WebViewService.evaluateNavigation(
          rawUrl: 'mailto:support@relunex.com',
          isMainFrame: true,
        ).action,
        NavigationActionType.openExternalSystem,
      );
    });

    test('identifies downloadable document URLs on in-app host', () {
      expect(
        WebViewService.isDownloadableDocumentUrl(
          Uri.parse('http://103.180.236.241:8080/packing-slip/123.pdf'),
        ),
        isTrue,
      );
      expect(
        WebViewService.isDownloadableDocumentUrl(
          Uri.parse('http://103.180.236.241:8080/reports/export?download=true'),
        ),
        isTrue,
      );
      expect(
        WebViewService.isDownloadableDocumentUrl(
          Uri.parse('http://103.180.236.241:8080/dashboard'),
        ),
        isFalse,
      );
    });

    test('recognizes benign cancelled navigation errors', () {
      expect(
        WebViewService.isIgnorableWebError(
          errorCode: -999,
          description: 'NSURLErrorDomain error -999',
        ),
        isTrue,
      );
      expect(
        WebViewService.isIgnorableWebError(
          errorCode: -1009,
          description: 'The Internet connection appears to be offline.',
        ),
        isFalse,
      );
    });
  });
}
