// The round "Add photo" button at the top of the registration form.
//
// Only holds the picked image; nothing is uploaded from here. The member does
// not exist until `register_member` returns, and the photo's storage path is
// keyed by the member's id, so the screen uploads it afterwards — and a failed
// upload costs the photo, never the member or the money taken with them.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:logfitness_flutter/app/brand.dart';

/// What the desk chose from the photo sheet.
enum RegisterPhotoChoice { camera, gallery, remove }

class RegisterPhotoButton extends StatelessWidget {
  const RegisterPhotoButton({
    required this.bytes,
    required this.onChoose,
    this.uploading = false,
    this.enabled = true,
    super.key,
  });

  /// The picked image, or null when none has been picked.
  final Uint8List? bytes;

  /// True while the photo is uploading after registration.
  final bool uploading;
  final bool enabled;
  final ValueChanged<RegisterPhotoChoice> onChoose;

  static const double _radius = 36;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final Uint8List? picked = bytes;

    final Widget avatar = Stack(
      alignment: Alignment.center,
      children: <Widget>[
        CircleAvatar(
          radius: _radius,
          backgroundColor: colors.surfaceContainerHighest,
          foregroundImage: picked == null ? null : MemoryImage(picked),
          child: Icon(
            Icons.add_a_photo_outlined,
            color: colors.onSurfaceVariant,
          ),
        ),
        if (uploading)
          const SizedBox(
            width: _radius * 2,
            height: _radius * 2,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
      ],
    );

    return Row(
      children: <Widget>[
        Semantics(
          button: true,
          label: picked == null ? 'Add photo' : 'Change photo',
          child: InkWell(
            key: const ValueKey<String>('register-photo'),
            customBorder: const CircleBorder(),
            onTap: enabled && !uploading ? () => _openSheet(context) : null,
            child: avatar,
          ),
        ),
        const SizedBox(width: Brand.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                uploading
                    ? 'Uploading photo…'
                    : picked == null
                    ? 'Add photo'
                    : 'Change photo',
                style: text.titleSmall,
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                'Optional. Helps the desk recognise them at check-in.',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final RegisterPhotoChoice? choice =
        await showModalBottomSheet<RegisterPhotoChoice>(
          context: context,
          showDragHandle: true,
          builder: (BuildContext sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ListTile(
                  key: const ValueKey<String>('register-photo-camera'),
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take photo'),
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(RegisterPhotoChoice.camera),
                ),
                ListTile(
                  key: const ValueKey<String>('register-photo-gallery'),
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(RegisterPhotoChoice.gallery),
                ),
                if (bytes != null)
                  ListTile(
                    key: const ValueKey<String>('register-photo-remove'),
                    leading: Icon(
                      Icons.delete_outline,
                      color: Theme.of(sheetContext).colorScheme.error,
                    ),
                    title: const Text('Remove photo'),
                    onTap: () => Navigator.of(
                      sheetContext,
                    ).pop(RegisterPhotoChoice.remove),
                  ),
              ],
            ),
          ),
        );
    if (choice != null) {
      onChoose(choice);
    }
  }
}

/// The picker source for a sheet choice; null for [RegisterPhotoChoice.remove].
ImageSource? imageSourceFor(RegisterPhotoChoice choice) => switch (choice) {
  RegisterPhotoChoice.camera => ImageSource.camera,
  RegisterPhotoChoice.gallery => ImageSource.gallery,
  RegisterPhotoChoice.remove => null,
};
