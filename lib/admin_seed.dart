import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:agroapp/services/firebase_seed_service.dart';
import 'package:flutter/foundation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  final result = await FirebaseSeedService.seedAdminUserIfNeeded();

  switch (result) {
    case SeedResult.created:
      if(kDebugMode) {
        debugPrint('✅ Usuario administrador creado exitosamente.');
      }
      break;
    case SeedResult.exists:
      if(kDebugMode){
        debugPrint('ℹ️ El usuario administrador ya existe.');
      }
      break;
    case SeedResult.error:
      if(kDebugMode){
          debugPrint('❌ Hubo un error al crear el usuario administrador.');
      }
      break;
  }
}
