import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Shows an image from a bundled asset, a URL, or a local file picked on
/// the device, with a warm placeholder when it can't be loaded.
class AppImage extends StatelessWidget {
  const AppImage(
    this.src, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius,
  });

  final String src;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext _, Object _, StackTrace? _) => _Placeholder(width: width, height: height);

    final Widget image;
    if (src.isEmpty) {
      image = _Placeholder(width: width, height: height);
    } else if (src.startsWith('assets/')) {
      image = Image.asset(src, width: width, height: height, fit: fit, errorBuilder: fallback);
    } else if (src.startsWith('http') || src.startsWith('blob:') || kIsWeb) {
      image = Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _Placeholder(width: width, height: height, loading: true),
      );
    } else {
      image = Image.file(File(src), width: width, height: height, fit: fit, errorBuilder: fallback);
    }

    if (radius == null) return image;
    return ClipRRect(borderRadius: radius!, child: image);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.width, this.height, this.loading = false});

  final double? width;
  final double? height;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: AppColors.cream,
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.restaurant_rounded, color: AppColors.primarySoft, size: 34),
    );
  }
}
