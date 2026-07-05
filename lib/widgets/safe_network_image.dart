import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class SafeNetworkImage extends StatelessWidget {
  const SafeNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.width,
    this.height,
  });

  final String url;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url.trim());
    final invalid = uri == null || !(uri.scheme == 'http' || uri.scheme == 'https');

    final child = invalid
        ? _placeholder(context)
        : CachedNetworkImage(
            imageUrl: url.trim(),
            width: width,
            height: height,
            fit: fit,
            placeholder: (_, __) => _shimmerPlaceholder(),
            errorWidget: (_, __, ___) => _placeholder(context),
          );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _placeholder(BuildContext context) =>
      Container(
        width: width,
        height: height,
        color: AppColors.surfaceElevated,
        alignment: Alignment.center,
        child: Icon(
          Icons.music_note_rounded,
          color: Colors.white.withValues(alpha: .35),
          size: height != null ? height! * .35 : 40,
        ),
      );

  Widget _shimmerPlaceholder() => Container(
        width: width,
        height: height,
        color: AppColors.shimmer,
      );
}
