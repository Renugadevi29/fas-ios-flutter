import 'package:material_ui/material_ui.dart';

import 'config/app_config.dart';
import 'config/app_theme.dart';
import 'screens/home_screen.dart';

/// Root Flutter application widget for FAS Inventory Management.
class FasInventoryApp extends StatelessWidget {
  const FasInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appDisplayName,
      debugShowCheckedModeBanner: false,
      theme: FasTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
