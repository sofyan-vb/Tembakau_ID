import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import 'photo_crop_dialog.dart';

class UserAvatarWidget extends StatelessWidget {
  final String? fotoProfil;
  final double radius;
  final bool onDarkBackground;
  final bool showRing;

  const UserAvatarWidget({
    super.key,
    this.fotoProfil,
    this.radius = 20,
    this.onDarkBackground = true,
    this.showRing = true,
  });

  static Uint8List? decodeBase64(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      var clean = raw.trim();
      final commaIdx = clean.indexOf(',');
      if (clean.startsWith('data:') && commaIdx != -1) {
        clean = clean.substring(commaIdx + 1);
      }
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = decodeBase64(fotoProfil);
    final ringColor = onDarkBackground
        ? Colors.white.withValues(alpha: 0.78)
        : AppTheme.primaryGreen.withValues(alpha: 0.35);

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: bytes != null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: onDarkBackground
                    ? [
                        Colors.white.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.12),
                      ]
                    : [
                        AppTheme.primaryGreen.withValues(alpha: 0.18),
                        AppTheme.accentAmber.withValues(alpha: 0.15),
                      ],
              ),
        border: showRing ? Border.all(color: ringColor, width: 1.6) : null,
      ),
      child: ClipOval(
        child: bytes != null
            ? Image.memory(
                bytes,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              )
            : Icon(
                Icons.person_rounded,
                size: radius * 1.15,
                color: onDarkBackground ? Colors.white : AppTheme.primaryGreen,
              ),
      ),
    );
  }
}

class ProfilePhotoPicker {
  static final ImagePicker _picker = ImagePicker();

  static Future<String?> pickImageAsDataUri(BuildContext context) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1080,
      maxHeight: 1080,
      imageQuality: 90,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return null;
    return PhotoCropDialog.show(context, imageBytes: bytes);
  }
}
