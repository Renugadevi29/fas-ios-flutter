import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';

class WebViewErrorState {
  const WebViewErrorState({
    required this.title,
    required this.message,
    required this.failingUrl,
    this.isHttpsError = false,
  });

  final String title;
  final String message;
  final String failingUrl;
  final bool isHttpsError;
}

/// Branded fallback view shown on network failures with retry and login reset.
class ErrorScreen extends StatelessWidget {
  const ErrorScreen({
    super.key,
    required this.errorState,
    required this.onRetry,
    required this.onReturnHome,
  });

  final WebViewErrorState errorState;
  final VoidCallback onRetry;
  final VoidCallback onReturnHome;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: FasTheme.warmSand,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: FasTheme.ivoryCream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: FasTheme.antiqueGold.withValues(alpha: 0.6),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: FasTheme.forestGreen.withValues(alpha: 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      errorState.isHttpsError
                          ? Icons.lock_outline
                          : Icons.wifi_off_rounded,
                      size: 48,
                      color: FasTheme.mutedBurgundy,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      errorState.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: FasTheme.forestGreen,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      errorState.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: FasTheme.mutedText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: FasTheme.warmSandLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: FasTheme.sandBorder),
                      ),
                      child: Text(
                        errorState.failingUrl,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          color: FasTheme.forestGreen.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: FasTheme.mutedBurgundy,
                          foregroundColor: FasTheme.ivoryCream,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                          'Try Again',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: FasTheme.warmSandLight,
                          foregroundColor: FasTheme.forestGreen,
                          side: const BorderSide(
                            color: FasTheme.antiqueGold,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onReturnHome,
                        icon: const Icon(Icons.home_outlined),
                        label: const Text(
                          'Return to Login',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
