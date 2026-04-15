import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  static const String cloudName = 'dbpiqg6rh';
  static const String apiKey = '526856777654919';
  static const String apiSecret = 'OX0-4iz-4-0KXS2-I19wyzWA36c';

  static String sanitizePublicId(String id) {
    return id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  static String generateSignature(Map<String, String> params, String apiSecret) {
    final sortedKeys = params.keys.toList()..sort();
    final paramString = sortedKeys.map((key) => '$key=${params[key]}').join('&');
    final stringToSign = '$paramString$apiSecret';
    final bytes = utf8.encode(stringToSign);
    final digest = sha1.convert(bytes);
    return digest.toString();
  }

  static Future<bool> deleteImage(String publicId) async {
    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/destroy');
      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final params = <String, String>{
        'public_id': publicId,
        'timestamp': timestamp.toString(),
        'invalidate': 'true',
      };

      final signature = generateSignature(params, apiSecret);

      final response = await http.post(
        uri,
        body: {
          ...params,
          'api_key': apiKey,
          'signature': signature,
        },
      );

      final responseBody = response.body;
      // Response of deleting
      if (response.statusCode == 200) {
        final jsonRes = json.decode(responseBody);
        final result = jsonRes['result'];
        return result == 'ok';
      } else if (response.statusCode == 404) {
        return true;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<String?> uploadImage(
      File imageFile, {
        required String folder,
        String? publicId,
        bool forceRefresh = true,
      }) async {
    try {
      if (!imageFile.existsSync()) {
        return null;
      }

      // Corregir folder para evitar barra doble
      final cleanedFolder = folder.endsWith('/')
          ? folder.substring(0, folder.length - 1)
          : folder;

      final sanitizedPublicId = (publicId != null && publicId.isNotEmpty)
          ? sanitizePublicId(publicId)
          : null;

      if (sanitizedPublicId != null) {
        final fullExistingPublicId = '$cleanedFolder/$sanitizedPublicId';
        await deleteImage(fullExistingPublicId);
        await _clearImageCache();
      }

      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final params = <String, String>{
        'folder': cleanedFolder,
        'timestamp': timestamp.toString(),
      };

      if (sanitizedPublicId != null) {
        params['public_id'] = sanitizedPublicId;
        params['overwrite'] = 'true';
        params['invalidate'] = 'true';
        params['unique_filename'] = 'false';
        params['use_filename'] = 'false';

      } else {
        if(kDebugMode){
          print('📤 Subiendo imagen');
        }
      }

      final signature = generateSignature(params, apiSecret);

      final request = http.MultipartRequest('POST', uri);
      request.fields.addAll(params);
      request.fields['api_key'] = apiKey;
      request.fields['signature'] = signature;

      final multipartFile = await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
        filename: sanitizedPublicId != null ? '$sanitizedPublicId.jpg' : null,
      );
      request.files.add(multipartFile);

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final jsonRes = json.decode(responseBody);
        String secureUrl = jsonRes['secure_url'];
        return secureUrl;
      } else {
        if(kDebugMode){
          print('❌ Error ${response.statusCode} subiendo imagen:');
        }
        return null;
      }
    } catch (e, stackTrace) {
      if(kDebugMode){
        print('❌ Excepción en uploadImage: $e');
        print('  - Stack trace: $stackTrace');
      }
      return null;
    }
  }

  static String _buildUrlWithCacheBuster(String originalUrl, String? version) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    if (!originalUrl.contains('upload/')) {
      return originalUrl;
    }

    final uploadIndex = originalUrl.indexOf('upload/') + 'upload/'.length;
    final baseUrl = originalUrl.substring(0, uploadIndex);
    String pathAfterUpload = originalUrl.substring(uploadIndex);

    List<String> urlSegments = pathAfterUpload.split('/');
    List<String> newSegments = [];

    // 1. Remover versión existente si está como 'v123...'
    if (urlSegments.isNotEmpty &&
        urlSegments[0].startsWith('v') &&
        RegExp(r'^v\d+$').hasMatch(urlSegments[0])) {
      urlSegments.removeAt(0);
    }

    // 2. Extraer transformaciones existentes si están al inicio
    String existingTransformations = '';
    if (urlSegments.isNotEmpty && urlSegments[0].contains(',')) {
      existingTransformations = urlSegments.removeAt(0);
    }

    List<String> transformations = [];

    if (existingTransformations.isNotEmpty) {
      transformations.addAll(existingTransformations.split(','));
    }

    if (!transformations.any((t) => t.startsWith('c_'))) transformations.add('c_fill');
    if (!transformations.any((t) => t.startsWith('f_'))) transformations.add('f_auto');
    if (!transformations.any((t) => t.startsWith('q_'))) transformations.add('q_auto');

    // 3. Eliminar cb_ anterior y agregar uno nuevo
    transformations.removeWhere((t) => t.startsWith('cb_'));
    transformations.add('cb_$timestamp');

    // 4. Insertar transformaciones
    newSegments.add(transformations.join(','));

    // NO volver a insertar 'v$version', ya viene en la URL original de Cloudinary

    // 5. Agregar el resto del path (ej: agroapp/profile/imagen.jpg)
    newSegments.addAll(urlSegments);

    // 6. Unir todo
    return baseUrl + newSegments.join('/');
  }


  static String getUrlWithCacheBuster(String originalUrl) {
    return _buildUrlWithCacheBuster(originalUrl, null);
  }

  static Future<void> _clearImageCache() async {
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (e) {
      if(kDebugMode){
        print('⚠️ Error limpiando caché de Flutter: $e');
      }
    }
  }

  static Future<void> clearImageCache() async {
    await _clearImageCache();
  }

  static String forceImageReload(String imageUrl) {
    if (imageUrl.isEmpty) return imageUrl;

    final timestamp = DateTime.now().millisecondsSinceEpoch;

    if (imageUrl.contains('cloudinary.com')) {
      return getUrlWithCacheBuster(imageUrl);
    }

    final separator = imageUrl.contains('?') ? '&' : '?';
    return '$imageUrl${separator}t=$timestamp';
  }

  static String? extractPublicId(String imageUrl) {
    try {
      final uri = Uri.parse(imageUrl);
      final parts = uri.pathSegments;

      final uploadIndex = parts.indexOf('upload');
      if (uploadIndex == -1 || uploadIndex + 1 >= parts.length) return null;

      // Excluir la versión si está en la siguiente posición
      int publicIdStart = uploadIndex + 1;
      if (parts[publicIdStart].startsWith('v') && RegExp(r'^v\d+$').hasMatch(parts[publicIdStart])) {
        publicIdStart++; // saltar la versión
      }

      // Reconstruir el public_id sin extensión
      final publicIdParts = parts.sublist(publicIdStart);
      final fullPath = publicIdParts.join('/');

      // Eliminar extensión
      final match = RegExp(r'^(.*)\.\w+$').firstMatch(fullPath);
      return match?.group(1) ?? fullPath;
    } catch (_) {
      return null;
    }
  }
}
