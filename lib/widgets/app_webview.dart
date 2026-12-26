import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/download_service.dart';
import '../services/media_picker_service.dart';
import '../services/permission_service.dart';
import '../services/webview_service.dart';
import 'error_screen.dart';

/// Stateful WebView wrapper configured for FAS authentication, forms,
/// file uploads, downloads, JS dialogs, and camera/media permissions.
class AppWebView extends StatefulWidget {
  const AppWebView({
    super.key,
    required this.onInitialLoadComplete,
    required this.onLoadingChanged,
    required this.onProgressChanged,
    required this.onErrorChanged,
    required this.onDownloadStatus,
    required this.onPermissionDenied,
    required this.onControllerReady,
  });

  final VoidCallback onInitialLoadComplete;
  final ValueChanged<bool> onLoadingChanged;
  final ValueChanged<double> onProgressChanged;
  final ValueChanged<WebViewErrorState?> onErrorChanged;
  final ValueChanged<DownloadOutcome> onDownloadStatus;
  final ValueChanged<String> onPermissionDenied;
  final ValueChanged<AppWebViewActions> onControllerReady;

  @override
  State<AppWebView> createState() => _AppWebViewState();
}

abstract class AppWebViewActions {
  Future<void> reload();
  Future<void> retry();
  Future<void> goHome();
  Future<bool> canGoBack();
  Future<void> goBack();
  Future<void> openNativeMediaPicker();
}

class _AppWebViewState extends State<AppWebView> implements AppWebViewActions {
  late final WebViewController _controller;
  final PermissionService _permissionService = PermissionService();
  final DownloadService _downloadService = DownloadService();
  final MediaPickerService _mediaPickerService = MediaPickerService();

  bool _initialComplete = false;
  Timer? _splashFallbackTimer;
  String? _lastAttemptedUrl;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void dispose() {
    _splashFallbackTimer?.cancel();
    super.dispose();
  }

  void _initController() {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final controller = WebViewController.fromPlatformCreationParams(
      params,
      onPermissionRequest: (WebViewPermissionRequest request) {
        unawaited(_handlePlatformPermissionRequest(request));
      },
    );
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(FasTheme.warmSand)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            widget.onProgressChanged(progress / 100.0);
          },
          onPageStarted: (String url) {
            _lastAttemptedUrl = url;
            widget.onErrorChanged(null);
            widget.onLoadingChanged(true);
          },
          onPageFinished: (String url) {
            _markInitialDone();
            widget.onLoadingChanged(false);
            widget.onProgressChanged(1.0);
          },
          onWebResourceError: (WebResourceError error) {
            if (error.isForMainFrame == false) {
              return;
            }
            if (WebViewService.isIgnorableWebError(
              errorCode: error.errorCode,
              description: error.description,
            )) {
              return;
            }

            _markInitialDone();
            widget.onLoadingChanged(false);

            final failingUrl =
                error.url ?? _lastAttemptedUrl ?? AppConfig.baseUri.toString();
            final message = WebViewService.friendlyErrorMessage(
              errorCode: error.errorCode,
              description: error.description,
            );
            final isHttpsIssue = error.errorCode == -1022 ||
                error.errorCode == -1200 ||
                error.errorCode == -1202;

            widget.onErrorChanged(
              WebViewErrorState(
                title: 'Unable to Load Application',
                message: message,
                failingUrl: failingUrl,
                isHttpsError: isHttpsIssue,
              ),
            );
          },
          onNavigationRequest: (NavigationRequest request) async {
            final decision = WebViewService.evaluateNavigation(
              rawUrl: request.url,
              isMainFrame: request.isMainFrame,
            );

            switch (decision.action) {
              case NavigationActionType.allowInWebView:
                final uri = decision.uri;
                if (uri != null &&
                    WebViewService.isDownloadableDocumentUrl(uri)) {
                  unawaited(_handleDocumentDownload(uri));
                  return NavigationDecision.prevent;
                }
                return NavigationDecision.navigate;

              case NavigationActionType.openInAppBrowser:
                if (decision.uri != null) {
                  await _launchExternal(
                    decision.uri!,
                    mode: LaunchMode.inAppBrowserView,
                  );
                }
                return NavigationDecision.prevent;

              case NavigationActionType.openExternalSystem:
                if (decision.uri != null) {
                  await _launchExternal(
                    decision.uri!,
                    mode: LaunchMode.externalApplication,
                  );
                }
                return NavigationDecision.prevent;

              case NavigationActionType.block:
                return NavigationDecision.prevent;
            }
          },
        ),
      )
      ..addJavaScriptChannel(
        'FASNativeBridge',
        onMessageReceived: (JavaScriptMessage message) {
          final payload = message.message.trim();
          if (payload == 'reload') {
            unawaited(reload());
          } else if (payload == 'open_media_picker') {
            unawaited(openNativeMediaPicker());
          } else if (payload.startsWith('download:')) {
            final raw = payload.substring('download:'.length).trim();
            final uri = Uri.tryParse(raw);
            if (uri != null) {
              unawaited(_handleDocumentDownload(uri));
            }
          }
        },
      )
      ..setOnJavaScriptAlertDialog((JavaScriptAlertDialogRequest request) async {
        await _showJsAlert(request.message);
      })
      ..setOnJavaScriptConfirmDialog((JavaScriptConfirmDialogRequest request) async {
        return _showJsConfirm(request.message);
      })
      ..setOnJavaScriptTextInputDialog(
        (JavaScriptTextInputDialogRequest request) async {
          return _showJsPrompt(request.message, request.defaultText ?? '');
        },
      );

    final platformController = controller.platform;
    if (platformController is WebKitWebViewController) {
      platformController
        ..setAllowsBackForwardNavigationGestures(true)
        ..setInspectable(kDebugMode);
    } else if (platformController is AndroidWebViewController) {
      platformController
        ..setMediaPlaybackRequiresUserGesture(false)
        ..setOnShowFileSelector((FileSelectorParams params) async {
          if (!mounted) {
            return <String>[];
          }
          final imagesOnly = params.acceptTypes.any(
            (type) => type.toLowerCase().startsWith('image/'),
          );
          final files = await _mediaPickerService.chooseFilesWithPreview(
            context,
            allowMultiple: params.mode == FileSelectorMode.openMultiple,
            imagesOnly: imagesOnly,
          );
          return files.map((file) => Uri.file(file.path).toString()).toList();
        });
    }

    _controller = controller;
    widget.onControllerReady(this);

    _lastAttemptedUrl = AppConfig.baseUri.toString();
    _controller.loadRequest(AppConfig.baseUri);

    _splashFallbackTimer = Timer(const Duration(seconds: 6), _markInitialDone);
  }

  void _markInitialDone() {
    _splashFallbackTimer?.cancel();
    if (!_initialComplete) {
      _initialComplete = true;
      widget.onInitialLoadComplete();
    }
  }

  Future<void> _handlePlatformPermissionRequest(
    WebViewPermissionRequest request,
  ) async {
    var allGranted = true;
    var deniedType = 'Camera';

    for (final resourceType in request.types) {
      if (resourceType == WebViewPermissionResourceType.camera) {
        final result = await _permissionService.ensureCameraPermission();
        if (!result.granted) {
          allGranted = false;
          deniedType = 'Camera';
          break;
        }
      } else if (resourceType == WebViewPermissionResourceType.microphone) {
        final result = await _permissionService.ensureMicrophonePermission();
        if (!result.granted) {
          allGranted = false;
          deniedType = 'Microphone';
          break;
        }
      }
    }

    if (allGranted) {
      await request.grant();
    } else {
      await request.deny();
      widget.onPermissionDenied(
        '$deniedType access is required for live capture. Please enable it in Settings.',
      );
    }
  }

  Future<void> _handleDocumentDownload(Uri uri) async {
    String? cookies;
    try {
      final result = await _controller.runJavaScriptReturningResult('document.cookie');
      cookies = result.toString().replaceAll('"', '');
    } catch (_) {
      cookies = null;
    }

    final outcome = await _downloadService.downloadAndShare(
      uri: uri,
      cookieHeader: cookies,
    );
    widget.onDownloadStatus(outcome);
  }

  Future<void> _launchExternal(Uri uri, {required LaunchMode mode}) async {
    try {
      final launched = await launchUrl(uri, mode: mode);
      if (!launched && mode != LaunchMode.externalApplication) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // Ignore unlaunchable custom schemes safely.
    }
  }

  Future<void> _showJsAlert(String message) async {
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FasTheme.ivoryCream,
        title: const Text(
          AppConfig.appDisplayName,
          style: TextStyle(color: FasTheme.forestGreen, fontWeight: FontWeight.w700),
        ),
        content: Text(message, style: const TextStyle(color: FasTheme.forestGreenDark)),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FasTheme.forestGreen),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<bool> _showJsConfirm(String message) async {
    if (!mounted) {
      return false;
    }
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FasTheme.ivoryCream,
        title: const Text(
          AppConfig.appDisplayName,
          style: TextStyle(color: FasTheme.forestGreen, fontWeight: FontWeight.w700),
        ),
        content: Text(message, style: const TextStyle(color: FasTheme.forestGreenDark)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: FasTheme.mutedText)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FasTheme.forestGreen),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<String> _showJsPrompt(String message, String defaultText) async {
    if (!mounted) {
      return '';
    }
    final textController = TextEditingController(text: defaultText);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FasTheme.ivoryCream,
        title: const Text(
          AppConfig.appDisplayName,
          style: TextStyle(color: FasTheme.forestGreen, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: const TextStyle(color: FasTheme.forestGreenDark)),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: const Text('Cancel', style: TextStyle(color: FasTheme.mutedText)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FasTheme.forestGreen),
            onPressed: () => Navigator.of(ctx).pop(textController.text),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    textController.dispose();
    return result ?? '';
  }

  @override
  Future<void> reload() async {
    widget.onErrorChanged(null);
    await _controller.reload();
  }

  @override
  Future<void> retry() async {
    widget.onErrorChanged(null);
    final current = await _controller.currentUrl();
    if (current != null && current.isNotEmpty && current != 'about:blank') {
      await _controller.reload();
    } else {
      await _controller.loadRequest(AppConfig.baseUri);
    }
  }

  @override
  Future<void> goHome() async {
    widget.onErrorChanged(null);
    await _controller.loadRequest(AppConfig.baseUri);
  }

  @override
  Future<bool> canGoBack() => _controller.canGoBack();

  @override
  Future<void> goBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    }
  }

  @override
  Future<void> openNativeMediaPicker() async {
    if (!mounted) {
      return;
    }
    await _mediaPickerService.chooseFilesWithPreview(context, imagesOnly: true);
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
