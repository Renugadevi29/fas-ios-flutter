import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

/// Top progress bar shown during in-app page transitions.
class LoadingProgressBar extends StatelessWidget {
  const LoadingProgressBar({
    super.key,
    required this.progress,
  });

  final double progress;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.05, 1.0);
    return SizedBox(
      height: 3,
      width: double.infinity,
      child: Stack(
        children: [
          Container(color: FasTheme.forestGreen.withValues(alpha: 0.12)),
          FractionallySizedBox(
            widthFactor: clamped,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [FasTheme.forestGreen, FasTheme.antiqueGold],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Branded full-screen loading indicator shown while initial content prepares.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({
    super.key,
    this.message = 'Loading FAS Inventory Management...',
  });

  final String message;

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
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 3,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(FasTheme.forestGreen),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: FasTheme.forestGreen,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  AppConfig.companyName,
                  style: TextStyle(
                    fontSize: 12,
                    color: FasTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
