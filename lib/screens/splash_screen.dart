import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

/// Native branded splash screen displayed while the FAS web app loads.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: [FasTheme.warmSandLight, FasTheme.warmSand],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const Spacer(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240, maxHeight: 220),
                child: Image.asset(
                  'assets/images/splash_logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.inventory_2_rounded,
                    size: 96,
                    color: FasTheme.forestGreen,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'FAS INVENTORY MANAGEMENT',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: FasTheme.forestGreen,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 48,
                height: 3.5,
                decoration: BoxDecoration(
                  color: FasTheme.antiqueGold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator.adaptive(
                  strokeWidth: 2.8,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(FasTheme.forestGreen),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Loading application...',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: FasTheme.leafGreen,
                ),
              ),
              const Spacer(),
              const Text(
                AppConfig.companyName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: FasTheme.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
