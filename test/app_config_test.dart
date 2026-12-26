import 'package:flutter_test/flutter_test.dart';

import 'package:fas_inventory_management/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('defaults to Staging environment and staging URL', () {
      expect(AppConfig.appDisplayName, 'FAS Inventory Management');
      expect(AppConfig.companyName, 'Relunex Technologies');
      expect(AppConfig.bundleId, 'com.relunex.fasinventory');
      expect(AppConfig.baseUri.toString(), AppConfig.defaultStagingUrl);
      expect(AppConfig.isHttpsContext, isFalse);
    });

    test('includes base host and Firebase/Google auth hosts in allowlist', () {
      final hosts = AppConfig.inAppHosts;
      expect(hosts, contains('103.180.236.241'));
      expect(hosts, contains('accounts.google.com'));
      expect(hosts, contains('identitytoolkit.googleapis.com'));
      expect(hosts, contains('securetoken.googleapis.com'));
    });

    test('supports expected receipt image extensions', () {
      expect(
        AppConfig.supportedReceiptExtensions,
        containsAll(<String>['jpg', 'jpeg', 'png', 'webp']),
      );
    });
  });
}
