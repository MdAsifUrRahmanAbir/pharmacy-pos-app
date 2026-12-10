import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';

/// Round avatar: an image (asset or bytes) when available, otherwise the
/// name's initials on a tint derived from the name.
class AvatarCircle extends StatelessWidget {
  final String name;
  final double size;
  final String? assetPath;
  final Uint8List? bytes;

  const AvatarCircle({
    super.key,
    required this.name,
    this.size = AppSizes.avatar,
    this.assetPath,
    this.bytes,
  });

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.tintFor(name);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.14), shape: BoxShape.circle),
      child: Text(
        initials(name),
        style: TextStyle(color: tint, fontWeight: FontWeight.w600, fontSize: size * 0.36),
      ),
    );

    Widget? image;
    if (bytes != null) {
      image = Image.memory(
        bytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => assetPath == null
            ? fallback
            : Image.asset(assetPath!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
      );
    } else if (assetPath != null) {
      image = Image.asset(
        assetPath!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    if (image == null) return fallback;
    return ClipOval(child: SizedBox(width: size, height: size, child: image));
  }
}
