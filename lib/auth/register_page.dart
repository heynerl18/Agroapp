import 'dart:io';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/widgets/producer/location_picker_widget.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:agroapp/theme/app_theme.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const Color greenColor = AppTheme.primaryColor;

  final String imageAssetPath = 'assets/profiles/user-image.png';
  String imageFilename = 'user-image.png';

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  String? _userType;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  double? _latitude;
  double? _longitude;

  final List<String> _userTypes = ['Productor', 'Cliente'];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _registerUser() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_userType == null) {
      _showMessage('Por favor, selecciona un tipo de usuario.', isError: true);
      return;
    }

    if(_userType == 'Productor' && (_latitude == null || _longitude == null)){
      _showMessage('Los productores deben proporcionar su ubicación.', isError: true);
      return;
    }

    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password != confirmPassword) {
      _showMessage('Las contraseñas no coinciden.', isError: true);
      return;
    }

    final isValidPassword = RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{6,}$').hasMatch(password);
    if (!isValidPassword) {
      _showMessage(
        'La contraseña debe tener al menos 6 caracteres, incluyendo letras y números.',
        isError: true
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: password,
      );

      final String userId = credential.user!.uid;

      String imageUrl = '';
      File imageFile;

      if (_selectedImage != null) {
        imageFile = File(_selectedImage!.path);
      } else {
        imageFile = await LocalStorageService.getAssetAsFile(imageAssetPath, imageFilename);
      }

      final uploadedUrl = await CloudinaryService.uploadImage(
        imageFile,
        folder: 'agroapp/profiles'
      );

      if (uploadedUrl != null) {
        imageUrl = uploadedUrl;
      } else {
        // Fallback: avatar generado con nombre
        final name = Uri.encodeComponent(_nameController.text.trim().isEmpty ? 'U' : _nameController.text.trim());
        imageUrl = 'https://ui-avatars.com/api/?name=$name&size=150&background=8DA43D&color=ffffff';
      }

      final newUser = AppUser(
        id: userId,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        imageUrl: imageUrl,
        role: _userType!,
        latitude: _userType == 'Productor' ? _latitude : null,
        longitude: _userType == 'Productor' ? _longitude : null,
      );

      await FirebaseStorageService.addRegisterUser(newUser);

      _showMessage('Usuario registrado con éxito como $_userType');
      Navigator.pushReplacementNamed(context, '/login');

    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _showMessage('El correo ya está en uso.', isError: true);
      } else if (e.code == 'invalid-email') {
        _showMessage('Correo electrónico inválido.', isError: true);

      } else {
        _showMessage('Error al registrar usuario: ${e.message}', isError: true);
      }
    } catch (e) {
      _showMessage('Ocurrió un error inesperado.', isError: true);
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

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _selectedImage = picked);
    }
  }

  void _onLocationChanged(double? latitude, double? longitude){
    setState(() {
      _latitude  = latitude;
      _longitude = longitude;
    });
  }

  Widget _buildFormField({
    required String labelText,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    int? maxLines = 1,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Este campo es requerido';
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: AppTheme.textFieldFillColor,
          errorStyle: const TextStyle(color: Colors.redAccent),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[700]!),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: greenColor),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Registro de Usuario', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: greenColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: greenColor, width: 3),
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey[700],
                      backgroundImage: _selectedImage != null
                          ? FileImage(File(_selectedImage!.path))
                          : const AssetImage('assets/profiles/user-image.png') as ImageProvider,
                      child: _selectedImage == null
                          ? const Icon(Icons.camera_alt, color: Colors.white, size: 40)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Registro', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Ingresa tus datos para registrarte', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 20),
                _buildFormField(labelText: 'Nombre Completo', controller: _nameController),
                _buildFormField(labelText: 'Correo Electrónico', controller: _emailController, keyboardType: TextInputType.emailAddress),
                _buildFormField(labelText: 'Número de Teléfono', controller: _phoneController, keyboardType: TextInputType.phone),
                _buildFormField(labelText: 'Dirección', controller: _addressController, maxLines: 2),
                _buildFormField(
                  labelText: 'Contraseña',
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                _buildFormField(
                  labelText: 'Confirmar Contraseña',
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirmPassword ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                    onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                  ),
                ),
                const SizedBox(height: 20),
                Row(children: const [Text('Tipo de usuario', style: TextStyle(color: Colors.white))]),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _userType,
                  style: const TextStyle(color: Colors.white),
                  dropdownColor: Colors.grey[900],
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppTheme.textFieldFillColor,
                    errorStyle: const TextStyle(color: Colors.redAccent),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[700]!),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: greenColor),
                    ),
                    errorBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Colors.redAccent),
                    ),
                    focusedErrorBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Colors.redAccent),
                    ),
                  ),
                  hint: const Text('Elige un tipo de usuario', style: TextStyle(color: Colors.white70)),
                  items: _userTypes.map((role) {
                    return DropdownMenuItem(value: role, child: Text(role));
                  }).toList(),
                  onChanged: (value) => setState(() => _userType = value),
                  validator: (value) => value == null ? 'Este campo es requerido' : null,
                ),
                if(_userType == 'Productor') ...[
                  const SizedBox(height: 20),
                  LocationPickerWidget(
                    title: 'Ubicación de tu negocio',
                    isRequired: true,
                    onLocationChanged: _onLocationChanged
                  )
                ],
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _registerUser,
                    icon: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Icon(Icons.person_add, color: Colors.white),
                    label: Text(
                      _isLoading ? 'Registrando...' : 'Registrar',
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
