import 'dart:io';
import 'package:flutter/material.dart';

class ImageUtils {
  static const String defaultImage = 'assets/profiles/user-image.png';

  // Método estándar para obtener un ImageProvider desde un path string
  static ImageProvider<Object> getImage(
      String? path, {
        String fallback = defaultImage,
        bool forceRefresh = false,
      }) {
    if (path == null || path.isEmpty) return AssetImage(fallback);

    if (path.startsWith('assets/')) return AssetImage(path);

    if (path.startsWith('http://') || path.startsWith('https://')) {
      // Si ya contiene versión como /upload/v123 no necesita cache buster
      if (path.contains('/upload/v')) return NetworkImage(path);

      if (forceRefresh) {
        final separator = path.contains('?') ? '&' : '?';
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        return NetworkImage('$path${separator}cb=$timestamp');
      }

      return NetworkImage(path);
    }

    final file = File(path);
    if (file.existsSync()) return FileImage(file);

    return AssetImage(fallback);
  }

  // Nueva función genérica para casos como EditProfilePage
  static ImageProvider<Object>? getProviderFromFileOrUrl({
    File? localFile,
    String? imageUrl,
    String fallback = defaultImage,
  }) {
    if (localFile != null) {
      return FileImage(localFile);
    }

    if (imageUrl != null && imageUrl.isNotEmpty) {
      if (imageUrl.startsWith('http')) {
        return NetworkImage(imageUrl);
      } else {
        final file = File(imageUrl);
        if (file.existsSync()) {
          return FileImage(file);
        }
      }
    }
    return AssetImage(fallback);
  }
}
