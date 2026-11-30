import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/storage.dart';
import '../theme.dart';

/// Lets the user choose, take, or remove a profile photo, then saves it.
/// Returns true if the photo changed.
Future<bool> pickProfilePhoto(BuildContext context, Storage s) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_library_rounded),
          title: const Text('Choose from gallery'),
          onTap: () => Navigator.pop(ctx, 'gallery'),
        ),
        ListTile(
          leading: const Icon(Icons.photo_camera_rounded),
          title: const Text('Take a photo'),
          onTap: () => Navigator.pop(ctx, 'camera'),
        ),
        if (s.avatarBase64 != null)
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: Brand.wrong),
            title: const Text('Remove photo'),
            onTap: () => Navigator.pop(ctx, 'remove'),
          ),
      ]),
    ),
  );
  if (choice == null) return false;
  if (choice == 'remove') {
    await s.setAvatarBase64(null);
    return true;
  }
  try {
    // Downscale so the photo stays small enough to keep in preferences.
    final file = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 80,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return false;
    await s.setAvatarBase64(base64Encode(await file.readAsBytes()));
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load that photo. Please try another one.')),
      );
    }
    return false;
  }
}
