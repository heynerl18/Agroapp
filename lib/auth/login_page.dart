import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/widgets/auth/complete_profile_sheet.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  static const Color greenColor = AppTheme.primaryColor;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _goHomeByRole(String role) {
    switch (role) {
      case 'Cliente':
        Navigator.pushReplacementNamed(context, '/client_layout');
        break;
      case 'Productor':
        Navigator.pushReplacementNamed(context, '/producer_layout');
        break;
      case 'Administrador':
        Navigator.pushReplacementNamed(context, '/admin_layout');
        break;
      default:
        _showMessage('Rol no reconocido.', isError: true);
    }
  }

  Future<void> _login(BuildContext context) async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        setState(() => _isLoading = false);
        _showMessage('No se encontraron datos del usuario.', isError: true);
        return;
      }

      final user = AppUser.fromMap(userDoc.data()!);
      await LocalStorageService.saveLoggedUser(user);
      if(!mounted) return;
      _goHomeByRole(user.role);

    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          errorMessage = 'Correo o contraseña incorrectos.';
          _emailController.clear();
          _passwordController.clear();
          break;
        case 'network-request-failed':
          errorMessage = 'Sin conexión a internet. Intenta de nuevo.';
          break;
        default:
          errorMessage = 'Error al iniciar sesión: ${e.message}';
      }
      _showMessage(errorMessage, isError: true);
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage('Ocurrió un error inesperado.', isError: true);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    final google = GoogleSignIn();

    try {

      final GoogleSignInAccount? googleUser = await google.signIn();
      if (googleUser == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final firebaseUser = userCredential.user!;
      final userRef = FirebaseFirestore.instance.collection('users').doc(firebaseUser.uid);
      final userDoc = await userRef.get();

      if (userDoc.exists) {
        final appUser = AppUser.fromMap(userDoc.data()!);

        final needsFix = (appUser.role.isEmpty || appUser.phone.isEmpty || appUser.address.isEmpty);
        if (needsFix) {
          if (mounted) setState(() => _isLoading = false);
          final fixed = await CompleteProfileSheet.open(
            context,
            uid: firebaseUser.uid,
            name: firebaseUser.displayName ?? '',
            email: firebaseUser.email ?? '',
            imageUrl: firebaseUser.photoURL ?? '',
          );
          if (fixed != null && mounted) {
            await LocalStorageService.saveLoggedUser(fixed);
            _goHomeByRole(fixed.role);
          }
          return;
        }

        await LocalStorageService.saveLoggedUser(appUser);
        if (!mounted) return;
        _goHomeByRole(appUser.role);
      } else {
        if (mounted) setState(() => _isLoading = false);

        final created = await CompleteProfileSheet.open(
          context,
          uid: firebaseUser.uid,
          name: firebaseUser.displayName ?? '',
          email: firebaseUser.email ?? '',
          imageUrl: firebaseUser.photoURL ?? '',
        );

        if (created != null && mounted) {
          _goHomeByRole(created.role);
        }
        return;
      }

    } on PlatformException catch(e){
      if (e.code == 'network_error') {
        _showMessage('No tienes conexión a internet. Inténtalo de nuevo.', isError: true);
      }

    } catch (e, stack) {

      if(kDebugMode){
        debugPrint('Error en login con Google: $e');
        debugPrintStack(stackTrace: stack);
      }
      _showMessage('Error al iniciar con Google: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: isError ? Colors.redAccent : greenColor,
        duration: Duration(seconds: isError ? 3 : 2),
      ));
  }

  Widget _buildFormField({
    required String label,
    IconData? icon,
    required TextEditingController controller,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Theme(
        data: Theme.of(context).copyWith(
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: greenColor,
            selectionColor: greenColor.withOpacity(0.4),
            selectionHandleColor: greenColor,
          ),
        ),
        child: TextFormField(
          controller: controller,
          obscureText: obscureText,
          style: const TextStyle(color: Colors.white),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Este campo es requerido';
            }
            return null;
          },
          decoration: InputDecoration(
            prefixIcon: icon != null ? Icon(icon, color: Colors.white70) : null,
            labelText: label,
            labelStyle: const TextStyle(color: Colors.white70),
            filled: true,
            fillColor: AppTheme.textFieldFillColor,
            errorStyle: const TextStyle(color: Colors.redAccent),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[700]!),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: AppTheme.primaryColor),
            ),
            errorBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: Colors.redAccent),
            ),
            suffixIcon: suffixIcon,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/logos/logo_campovia.png',
                    height: 150,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  'Bienvenido',
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Inicia sesión con tu cuenta',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 40),

                _buildFormField(
                  label: 'Correo Electrónico',
                  icon: Icons.email,
                  controller: _emailController,
                ),
                _buildFormField(
                  label: 'Contraseña',
                  icon: Icons.lock,
                  obscureText: _obscurePassword,
                  controller: _passwordController,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : () => _login(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Iniciando...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.login, color: Colors.white),
                        SizedBox(width: 12),
                        Text(
                          'Iniciar Sesión',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _loginWithGoogle,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white70),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Image.asset(
                      'assets/icons/google.png',
                      height: 20,
                    ),
                    label: const Text(
                      'Iniciar con Google',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                ),

                TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/register');
                  },
                  child: const Text(
                    '¿No tienes cuenta? Regístrate',
                    style: TextStyle(color: greenColor),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/forgot_password'),
                  child: const Text('¿Olvidaste tu contraseña?', style: TextStyle(color: AppTheme.primaryColor),),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
