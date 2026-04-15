import 'dart:io';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:agroapp/theme/app_theme.dart';

class UserModal extends StatefulWidget {
  final AppUser? user; // null = nuevo

  const UserModal({super.key, this.user});

  @override
  State<UserModal> createState() => _UserModalState();
}

class _UserModalState extends State<UserModal> {
  static const Color appGreenColor = AppTheme.primaryColor;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  XFile? _newImage;

  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _addressCtrl;
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  String? _role;
  bool? _subscription;
  bool _loading = false;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final List<String> _roles = ['Cliente', 'Productor', 'Administrador'];

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _nameCtrl = TextEditingController(text: u?.name ?? '');
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    _addressCtrl = TextEditingController(text: u?.address ?? '');
    _role = u?.role;
    _subscription = u?.subscription;
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _newImage = picked);
    }
  }

  Future<String> resolveFinalImageUrl({
    required AppUser? user,
    required XFile? newImage,
  }) async {
    // 1. Si se seleccionó una nueva imagen manualmente
    if (newImage != null) {
      final file = File(newImage.path);
      final publicId = user?.id != null ? 'agroapp/profiles/${user!.id}' : null;

      final uploaded = await CloudinaryService.uploadImage(
        file,
        folder: 'agroapp/profiles',
        publicId: publicId,
      );

      if (uploaded != null) return uploaded;
    }

    // 2. Si se está editando y ya hay una imagen almacenada
    if (user?.imageUrl != null && user!.imageUrl.isNotEmpty) {
      return user.imageUrl;
    }

    // 3. Si es nuevo y no seleccionó imagen: usar asset local por defecto y subirla
    try {
      final file = await LocalStorageService.getAssetAsFile(
        'assets/profiles/user-image.png',
        'user-image.png',
      );

      final uploaded = await CloudinaryService.uploadImage(
        file,
        folder: 'agroapp/profiles',
      );

      if (uploaded != null) return uploaded;
    } catch (_) {
      // Continúa al fallback si falla subir el asset
    }

    // 4. Fallback
    final fallbackName = Uri.encodeComponent(user?.name.trim().isNotEmpty == true ? user!.name : 'U');
    return 'https://ui-avatars.com/api/?name=$fallbackName&size=150&background=8DA43D&color=ffffff';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _role == null) return;

    setState(() => _loading = true);

    try {
      String imageUrl = await resolveFinalImageUrl(
          user: widget.user,
          newImage: _newImage
      );

      String uid;
      if (widget.user == null) {

        if (_passwordCtrl.text.isEmpty || _confirmPasswordCtrl.text.isEmpty) {
          setState(() => _loading = false);
          return;
        }

        if (_passwordCtrl.text != _confirmPasswordCtrl.text) {
          _showMessage('Las contraseñas no coinciden', isError: true);
          setState(() => _loading = false);
          return;
        }

        try {
          final credential = await FirebaseStorageService.registerUserWithEmail(
            _emailCtrl.text.trim(),
            _passwordCtrl.text.trim(),
          );
          uid = credential.user!.uid;
        } catch (e) {
          _showMessage('Error al registrar usuario: $e', isError: true);
          setState(() => _loading = false);
          return;
        }
      } else {
        uid = widget.user!.id;
      }

      final user = AppUser(
        id: uid,
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        role: _role!,
        imageUrl: imageUrl,
        subscription: _role == 'Productor' ? (_subscription ?? false) : null,
      );

      if (widget.user == null) {
        await FirebaseStorageService.addRegisterUser(user);
      } else {
        await FirebaseStorageService.updateUser(user);
      }

      if (mounted) Navigator.pop(context, user);
    } catch (e) {
      _showMessage('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: isError ? Colors.redAccent : appGreenColor,
        duration: Duration(seconds: isError ? 3 : 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: _loading,
      child: Material(
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 8,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Barra de arrastre (drag handle)
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[700],
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Text(
                    widget.user == null ? 'Agregar Usuario' : 'Editar Usuario',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 15),
                  GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 40,
                      backgroundImage: _newImage != null
                          ? FileImage(File(_newImage!.path))
                          : (widget.user?.imageUrl != null
                          ? NetworkImage(widget.user!.imageUrl)
                          : const AssetImage('assets/profiles/user-image.png')) as ImageProvider,
                      child: _newImage == null && widget.user?.imageUrl == null
                          ? const Icon(Icons.camera_alt, color: Colors.white)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _textField(_nameCtrl, 'Nombre'),
                  _textField(_emailCtrl, 'Correo', keyboardType: TextInputType.emailAddress),
                  _textField(_phoneCtrl, 'Teléfono', keyboardType: TextInputType.phone),
                  _textField(_addressCtrl, 'Dirección', maxLines: 2),
                  if (widget.user == null) ...[
                    _passwordField(_passwordCtrl, 'Contraseña', _obscurePassword, () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    }),
                    _passwordField(_confirmPasswordCtrl, 'Confirmar Contraseña', _obscureConfirm, () {
                      setState(() => _obscureConfirm = !_obscureConfirm);
                    }),
                  ],
                  DropdownButtonFormField<String>(
                    value: _role,
                    items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (value) {
                      setState(() {
                        _role = value;
                        if (value != 'Productor') {
                          _subscription = null;
                        } else {
                          _subscription ??= false;
                        }
                      });
                    },
                    decoration: _inputDecoration('Rol'),
                    style: const TextStyle(color: Colors.white),
                    dropdownColor: Colors.grey[900],
                    validator: (value) => value == null ? 'Seleccione un rol' : null,
                  ),

                  if (_role == 'Productor') ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[700]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Estado de Suscripción',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _subscription = true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                      color: _subscription == true ? Colors.green.withOpacity(0.2) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _subscription == true ? Colors.green : Colors.grey[600]!,
                                        width: 2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          color: _subscription == true ? Colors.green : Colors.grey[600],
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'ACTIVO',
                                          style: TextStyle(
                                            color: _subscription == true ? Colors.green : Colors.grey[400],
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _subscription = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                      color: _subscription == false ? Colors.red.withOpacity(0.2) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _subscription == false ? Colors.red : Colors.grey[600]!,
                                        width: 2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.cancel,
                                          color: _subscription == false ? Colors.red : Colors.grey[600],
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'INACTIVO',
                                          style: TextStyle(
                                            color: _subscription == false ? Colors.red : Colors.grey[400],
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_subscription != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _subscription == true
                                  ? 'El productor tiene acceso completo a todas las funciones.'
                                  : 'El productor tiene acceso limitado a las funciones.',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _loading ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.white),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            'Cancelar',
                            style: TextStyle(color: Colors.white.withOpacity(_loading ? 0.5 : 1.0)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _loading ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: appGreenColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: _loading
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
                                'Guardando...',
                                style: TextStyle(color: Colors.white, fontSize: 16),
                              ),
                            ],
                          )
                              : const Text('Guardar', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _textField(TextEditingController controller, String label,
      {TextInputType keyboardType = TextInputType.text, int? maxLines = 1, bool obscureText = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLines: obscureText ? 1 : maxLines,
        style: const TextStyle(color: Colors.white),
        validator: (value) => value == null || value.isEmpty ? 'Campo requerido' : null,
        decoration: _inputDecoration(label),
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, String label, bool obscure, VoidCallback toggle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        validator: (value) => value == null || value.isEmpty ? 'Campo requerido' : null,
        decoration: _inputDecoration(label).copyWith(
          suffixIcon: IconButton(
            icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
            onPressed: toggle,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.grey[800],
      errorStyle: const TextStyle(color: Colors.redAccent),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[700]!),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: appGreenColor),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Colors.redAccent),
      ),
    );
  }
}