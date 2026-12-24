import 'dart:convert';
import 'dart:io';

import 'package:kantinku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Menampilkan gambar menu dari asset, URL http(s), data URL base64, atau file lokal.
class MenuImage extends StatelessWidget {
  final String? source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const MenuImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final image = _build();
    if (borderRadius == null) return image;
    return ClipRRect(borderRadius: borderRadius!, child: image);
  }

  Widget _build() {
    final src = source?.trim() ?? '';
    if (src.isEmpty) return _placeholder();

    if (src.startsWith('assets/')) {
      return Image.asset(src, fit: fit, width: width, height: height,
          errorBuilder: (_, _, _) => _placeholder());
    }

    if (src.startsWith('data:image')) {
      try {
        final base64Part = src.split(',').last;
        return Image.memory(base64Decode(base64Part),
            fit: fit, width: width, height: height,
            errorBuilder: (_, _, _) => _placeholder());
      } catch (_) {
        return _placeholder();
      }
    }

    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(src, fit: fit, width: width, height: height,
          errorBuilder: (_, _, _) => _placeholder());
    }

    final file = File(src);
    if (file.isAbsolute) {
      return Image.file(file, fit: fit, width: width, height: height,
          errorBuilder: (_, _, _) => _placeholder());
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppTheme.terracotta,
      child: const Center(
        child: Icon(Icons.restaurant_rounded, color: Colors.white, size: 44),
      ),
    );
  }
}
