import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:agroapp/services/local_storage_service.dart';

class AuthService {
  static Future<void> signOutAll() async {
    try {
      // 1) Firebase
      await FirebaseAuth.instance.signOut();
      // 2) Google (cierra sesión local)
      final google = GoogleSignIn();
      await google.signOut();
      // 3) Opcional: revocar el acceso para forzar selector/consentimiento
      try { await google.disconnect(); } catch (_) {}
      // 4) Tu cache local
      await LocalStorageService.clearLoggedUser();
    } catch (e) {}
  }
}
