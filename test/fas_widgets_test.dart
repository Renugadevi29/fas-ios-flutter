import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fas_inventory_management/config/app_theme.dart';
import 'package:fas_inventory_management/screens/splash_screen.dart';
import 'package:fas_inventory_management/widgets/error_screen.dart';
import 'package:fas_inventory_management/widgets/loading_screen.dart';

void main() {
  testWidgets('SplashScreen renders branding and loading text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: FasTheme.lightTheme,
        home: const Scaffold(body: SplashScreen()),
      ),
    );

    expect(find.text('FAS INVENTORY MANAGEMENT'), findsOneWidget);
    expect(find.text('Loading application...'), findsOneWidget);
    expect(find.text('Relunex Technologies'), findsOneWidget);
  });

  testWidgets('ErrorScreen displays error details and triggers callbacks',
      (tester) async {
    var retried = false;
    var returnedHome = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: FasTheme.lightTheme,
        home: Scaffold(
          body: ErrorScreen(
            errorState: const WebViewErrorState(
              title: 'Unable to Load Application',
              message: 'No internet connection detected.',
              failingUrl: 'http://103.180.236.241:8080/',
            ),
            onRetry: () => retried = true,
            onReturnHome: () => returnedHome = true,
          ),
        ),
      ),
    );

    expect(find.text('Unable to Load Application'), findsOneWidget);
    expect(find.text('No internet connection detected.'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();
    expect(retried, isTrue);

    await tester.tap(find.text('Return to Login'));
    await tester.pump();
    expect(returnedHome, isTrue);
  });

  testWidgets('LoadingScreen renders message and company name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: FasTheme.lightTheme,
        home: const Scaffold(body: LoadingScreen()),
      ),
    );

    expect(find.text('Loading FAS Inventory Management...'), findsOneWidget);
    expect(find.text('Relunex Technologies'), findsOneWidget);
  });
}
