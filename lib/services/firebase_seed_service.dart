import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum SeedResult { created, exists, error }

class FirebaseSeedService {
  static Future<SeedResult> seedAdminUserIfNeeded({
    String email = 'agroapp2025@gmail.com',
    String password = 'admin1234',
    String name = 'Admin',
    String phone = '00000000',
    String address = 'Sede Central',
    String role = 'Administrador',
    String imageAssetPath = 'assets/profiles/user-image.png',
    String imageFilename = 'user-image.png',
    String cloudinaryFolder = 'agroapp/profile',
  }) async {
    try {

      if(kDebugMode){
        debugPrint('[FirebaseSeed] Intentando iniciar sesión como $email...');
      }

      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        if(kDebugMode){
          debugPrint('❌ Usuario autenticado es null.');
        }
        return SeedResult.error;
      }

      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        if(kDebugMode){
          debugPrint('[FirebaseSeed] Usuario ya está registrado en Firestore.');
        }
        return SeedResult.exists;
      }
      if(kDebugMode){
        debugPrint('[FirebaseSeed] Usuario existe en Auth pero no en Firestore. Creando perfil...');
      }
      final file = await LocalStorageService.getAssetAsFile(imageAssetPath, imageFilename);
      final imageUrl = await CloudinaryService.uploadImage(file, folder: cloudinaryFolder) ??
          'https://via.placeholder.com/150';

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'id': user.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'imageUrl': imageUrl,
        'role': role,
      });

      if(kDebugMode){
        debugPrint('✅ Perfil del usuario creado en Firestore.');
      }
      return SeedResult.created;

    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        if(kDebugMode){
          debugPrint('[FirebaseSeed] Usuario no válido, creando nuevo usuario...');
        }
        try {
          final newAdmin = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );

          final file = await LocalStorageService.getAssetAsFile(imageAssetPath, imageFilename);
          final imageUrl = await CloudinaryService.uploadImage(file, folder: cloudinaryFolder) ??
              'https://via.placeholder.com/150';

          await FirebaseFirestore.instance.collection('users').doc(newAdmin.user!.uid).set({
            'id': newAdmin.user!.uid,
            'name': name,
            'email': email,
            'phone': phone,
            'address': address,
            'imageUrl': imageUrl,
            'role': role,
          });
          if(kDebugMode){
            debugPrint('✅ Usuario administrador creado con éxito.');
          }
          return SeedResult.created;

        } catch (createError) {
          if(kDebugMode){
            debugPrint('❌ Error al crear usuario: $createError');
          }
          return SeedResult.error;
        }
      } else {
        if(kDebugMode){
          debugPrint('❌ Error inesperado en autenticación: ${e.message}');
        }
        return SeedResult.error;
      }
    } catch (e, stack) {
      if(kDebugMode){
        debugPrint('❌ Excepción inesperada: $e');
        debugPrint('🪵 Stack: $stack');
      }
      return SeedResult.error;
    }
  }

}
