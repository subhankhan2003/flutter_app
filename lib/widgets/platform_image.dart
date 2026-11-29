import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'platform_image_stub.dart' if (dart.library.io) 'platform_image_io.dart';

/// A cross-platform image widget that works on both mobile (File) and web (blob URL).
/// On web, dart:io File doesn't work, so we use Image.network for blob: URLs.
class PlatformImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  const PlatformImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      // On web, the path is a blob: URL or data: URL — use Image.network
      return Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return _placeholder(context);
        },
      );
    }
    // On mobile/desktop, use File
    return Image.file(
      getFile(path),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return _placeholder(context);
      },
    );
  }

  Widget _placeholder(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Icon(Icons.broken_image, color: Theme.of(context).disabledColor),
    );
  }
}

/// A cross-platform image provider for use in BoxDecoration's DecorationImage.
/// Returns NetworkImage on web, FileImage on mobile/desktop.
ImageProvider platformImageProvider(String path) {
  if (kIsWeb) {
    return NetworkImage(path);
  }
  return FileImage(getFile(path));
}
