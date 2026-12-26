import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import 'permission_service.dart';

enum MediaSelectionSource {
  camera,
  photoLibrary,
  files,
}

class SelectedMediaFile {
  const SelectedMediaFile({
    required this.path,
    required this.name,
    required this.isImage,
  });

  final String path;
  final String name;
  final bool isImage;
}

/// Provides native camera capture, photo library access, document picking,
/// and receipt image previews for JPG/JPEG/PNG/WEBP and document uploads.
class MediaPickerService {
  MediaPickerService({
    ImagePicker? imagePicker,
    PermissionService? permissionService,
  })  : _imagePicker = imagePicker ?? ImagePicker(),
        _permissionService = permissionService ?? PermissionService();

  final ImagePicker _imagePicker;
  final PermissionService _permissionService;

  static bool isSupportedImageName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) {
      return false;
    }
    final ext = name.substring(dot + 1).toLowerCase();
    return AppConfig.supportedReceiptExtensions.contains(ext);
  }

  Future<SelectedMediaFile?> pickFromCamera() async {
    final permission = await _permissionService.ensureCameraPermission();
    if (!permission.granted) {
      return null;
    }
    final picked = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 88,
    );
    if (picked == null) {
      return null;
    }
    return SelectedMediaFile(
      path: picked.path,
      name: picked.name,
      isImage: true,
    );
  }

  Future<SelectedMediaFile?> pickFromGallery() async {
    final permission = await _permissionService.ensurePhotoLibraryPermission();
    if (!permission.granted) {
      return null;
    }
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (picked == null) {
      return null;
    }
    return SelectedMediaFile(
      path: picked.path,
      name: picked.name,
      isImage: true,
    );
  }

  Future<List<SelectedMediaFile>> pickDocuments({
    bool allowMultiple = false,
    List<String>? allowedExtensions,
  }) async {
    final extensions =
        allowedExtensions ?? <String>[...AppConfig.supportedReceiptExtensions, 'pdf'];
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: allowMultiple,
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (result == null) {
      return const <SelectedMediaFile>[];
    }
    return result.files
        .where((file) => file.path != null && file.path!.isNotEmpty)
        .map(
          (file) => SelectedMediaFile(
            path: file.path!,
            name: file.name,
            isImage: isSupportedImageName(file.name),
          ),
        )
        .toList();
  }

  /// Presents a native source chooser and optional receipt image preview.
  Future<List<SelectedMediaFile>> chooseFilesWithPreview(
    BuildContext context, {
    bool allowMultiple = false,
    bool imagesOnly = false,
  }) async {
    final source = await showModalBottomSheet<MediaSelectionSource>(
      context: context,
      backgroundColor: FasTheme.ivoryCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  imagesOnly ? 'Upload Receipt Image' : 'Select File',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: FasTheme.forestGreen,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.camera_alt, color: FasTheme.forestGreen),
                  title: const Text('Take Photo'),
                  subtitle: const Text('Capture receipt or inventory image'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(MediaSelectionSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library, color: FasTheme.forestGreen),
                  title: const Text('Photo Library'),
                  subtitle: const Text('JPG, JPEG, PNG or WEBP'),
                  onTap: () => Navigator.of(sheetContext)
                      .pop(MediaSelectionSource.photoLibrary),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open, color: FasTheme.forestGreen),
                  title: const Text('Browse Files'),
                  subtitle: Text(
                    imagesOnly
                        ? 'Select receipt image from device'
                        : 'Select receipt or document',
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(MediaSelectionSource.files),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) {
      return const <SelectedMediaFile>[];
    }

    switch (source) {
      case MediaSelectionSource.camera:
        final photo = await pickFromCamera();
        if (photo == null) {
          return const <SelectedMediaFile>[];
        }
        if (context.mounted) {
          final confirmed = await showReceiptPreviewDialog(context, photo);
          if (!confirmed) {
            return const <SelectedMediaFile>[];
          }
        }
        return <SelectedMediaFile>[photo];

      case MediaSelectionSource.photoLibrary:
        final photo = await pickFromGallery();
        if (photo == null) {
          return const <SelectedMediaFile>[];
        }
        if (context.mounted) {
          final confirmed = await showReceiptPreviewDialog(context, photo);
          if (!confirmed) {
            return const <SelectedMediaFile>[];
          }
        }
        return <SelectedMediaFile>[photo];

      case MediaSelectionSource.files:
        return pickDocuments(
          allowMultiple: allowMultiple,
          allowedExtensions: imagesOnly ? AppConfig.supportedReceiptExtensions : null,
        );
    }
  }

  /// Displays a branded receipt preview dialog before attaching an image.
  Future<bool> showReceiptPreviewDialog(
    BuildContext context,
    SelectedMediaFile file,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: FasTheme.ivoryCream,
          title: const Text(
            'Preview Receipt',
            style: TextStyle(
              color: FasTheme.forestGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: Image.file(
                    File(file.path),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                file.name,
                style: const TextStyle(
                  fontSize: 12,
                  color: FasTheme.mutedText,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Retake / Cancel',
                style: TextStyle(color: FasTheme.mutedBurgundy),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: FasTheme.forestGreen,
                foregroundColor: FasTheme.ivoryCream,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Use Photo'),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }
}
