import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../services/download_service.dart';
import '../services/permission_service.dart';
import '../widgets/app_webview.dart';
import '../widgets/error_screen.dart';
import '../widgets/loading_screen.dart';
import 'splash_screen.dart';

/// Primary container screen hosting the FAS WebView, splash overlay,
/// top loading bar, offline recovery, and permission prompts.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PermissionService _permissionService = PermissionService();

  AppWebViewActions? _webViewActions;
  bool _initialLoadDone = false;
  bool _isLoading = true;
  double _progress = 0.0;
  WebViewErrorState? _errorState;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _wasOffline = false;

  @override
  void initState() {
    super.initState();
    _connectivitySub = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (_wasOffline && !offline && _errorState != null) {
        _webViewActions?.retry();
      }
      _wasOffline = offline;
    });
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              isError ? FasTheme.mutedBurgundy : FasTheme.forestGreenDark,
          content: Text(message),
        ),
      );
  }

  Future<void> _showPermissionSettingsDialog(String message) async {
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FasTheme.ivoryCream,
        title: const Text(
          'Permission Required',
          style: TextStyle(
            color: FasTheme.forestGreen,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(color: FasTheme.forestGreenDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: FasTheme.mutedText),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FasTheme.forestGreen),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _permissionService.openDeviceSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleBackNavigation() async {
    final actions = _webViewActions;
    if (actions != null && await actions.canGoBack()) {
      await actions.goBack();
      return;
    }
    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          unawaited(_handleBackNavigation());
        }
      },
      child: Scaffold(
        backgroundColor: FasTheme.warmSand,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              AppWebView(
                onControllerReady: (actions) => _webViewActions = actions,
                onInitialLoadComplete: () {
                  if (mounted && !_initialLoadDone) {
                    setState(() => _initialLoadDone = true);
                  }
                },
                onLoadingChanged: (loading) {
                  if (mounted && _isLoading != loading) {
                    setState(() => _isLoading = loading);
                  }
                },
                onProgressChanged: (progress) {
                  if (mounted) {
                    setState(() => _progress = progress);
                  }
                },
                onErrorChanged: (error) {
                  if (mounted) {
                    setState(() => _errorState = error);
                  }
                },
                onDownloadStatus: (DownloadOutcome outcome) {
                  _showSnack(outcome.message, isError: !outcome.success);
                },
                onPermissionDenied: (String message) {
                  unawaited(_showPermissionSettingsDialog(message));
                },
              ),
              if (_isLoading && _initialLoadDone && _errorState == null)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LoadingProgressBar(progress: _progress),
                ),
              if (_errorState != null)
                Positioned.fill(
                  child: ErrorScreen(
                    errorState: _errorState!,
                    onRetry: () => _webViewActions?.retry(),
                    onReturnHome: () => _webViewActions?.goHome(),
                  ),
                ),
              if (!_initialLoadDone)
                const Positioned.fill(
                  child: SplashScreen(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
