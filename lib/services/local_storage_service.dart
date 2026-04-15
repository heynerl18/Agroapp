import 'dart:convert';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

class LocalStorageService {

  static const _loggedUserKey = 'logged_user';

  // User Logged
  static Future<void> saveLoggedUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_loggedUserKey, jsonEncode(user.toMap()));
  }

  static Future<AppUser?> getLoggedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_loggedUserKey);

    if (userJson != null) {
      final Map<String, dynamic> data = jsonDecode(userJson);
      return AppUser.fromMap(data);
    }
    return null;
  }

  static Future<void> clearLoggedUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_loggedUserKey);
  }

  // Enviar a cloudinary si el usuario no seleccionó una imagen.
  static Future<File> getAssetAsFile(String assetPath, String filename) async {
    final byteData = await rootBundle.load(assetPath);
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$filename');
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file;
  }

}
