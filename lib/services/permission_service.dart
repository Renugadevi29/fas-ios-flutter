import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Result of a native permission check/request.
class PermissionOutcome {
  const PermissionOutcome({
    required this.granted,
    required this.permanentlyDenied,
  });

  final bool granted;
  final bool permanentlyDenied;
}

/// Manages native camera, microphone, and photo library permissions.
class PermissionService {
  Future<PermissionOutcome> ensureCameraPermission() =>
      _requestPermission(Permission.camera);

  Future<PermissionOutcome> ensureMicrophonePermission() =>
      _requestPermission(Permission.microphone);

  Future<PermissionOutcome> ensurePhotoLibraryPermission() =>
      _requestPermission(Permission.photos);

  Future<bool> openDeviceSettings() => openAppSettings();

  Future<PermissionOutcome> _requestPermission(Permission permission) async {
    if (kIsWeb) {
      return const PermissionOutcome(granted: true, permanentlyDenied: false);
    }

    var status = await permission.status;
    if (status.isGranted || status.isLimited) {
      return const PermissionOutcome(granted: true, permanentlyDenied: false);
    }

    if (status.isPermanentlyDenied || status.isRestricted) {
      return const PermissionOutcome(granted: false, permanentlyDenied: true);
    }

    status = await permission.request();
    return PermissionOutcome(
      granted: status.isGranted || status.isLimited,
      permanentlyDenied: status.isPermanentlyDenied || status.isRestricted,
    );
  }
}
