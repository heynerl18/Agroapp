import 'dart:io';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:agroapp/widgets/producer/location_picker_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:agroapp/theme/app_theme.dart';

const Color greenColor = AppTheme.primaryColor;

class EditProfilePage extends StatefulWidget {
  final AppUser? user;

  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {

  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;

  String? _selectedUserType;
  File? _imageFile;
  String? _currentImageUrl;
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  bool _isImageUploading = false;

  Key _imageKey = UniqueKey();

  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.name);
    _emailController = TextEditingController(text: widget.user?.email);
    _phoneController = TextEditingController(text: widget.user?.phone);
    _addressController = TextEditingController(text: widget.user?.address);
    _selectedUserType = widget.user?.role;
    _latitude = widget.user?.latitude;
    _longitude = widget.user?.longitude;
    _currentImageUrl = widget.user?.imageUrl;

    final imageUrl = widget.user?.imageUrl ?? '';
    if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      final file = File(imageUrl);
      if (file.existsSync()) {
        _imageFile = file;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          PaintingBinding.instance.imageCache.clear();
          PaintingBinding.instance.imageCache.clearLiveImages();
          _imageKey = UniqueKey();
        });
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Error al seleccionar imagen: $e', isError: true);
      }
    }
  }

  void _onLocationChanged(double? latitude, double? longitude) {
    setState(() {
      _latitude = latitude;
      _longitude = longitude;
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: isError ? Colors.redAccent : greenColor,
        duration: Duration(seconds: isError ? 3 : 2),
      ));
  }

  Future<void> _saveProfileChanges(BuildContext context) async {
    if (_isUploading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (widget.user!.role == 'Productor' && (_latitude == null || _longitude == null)) {
      _showMessage('Los productores deben proporcionar su ubicación.', isError: true);
      return;
    }

    setState(() => _isUploading = true);

    try {
      String imageUrl = _currentImageUrl ?? widget.user!.imageUrl;

      if (_imageFile != null) {
        setState(() => _isImageUploading = true);

        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();

        final uploadedUrl = await CloudinaryService.uploadImage(
          _imageFile!,
          folder: 'agroapp',
          publicId: widget.user!.id,
          forceRefresh: true,
        );

        setState(() => _isImageUploading = false);

        if (uploadedUrl != null) {
          setState(() {
            _currentImageUrl = uploadedUrl;
            _imageKey = UniqueKey();
          });

          PaintingBinding.instance.imageCache.clear();
          PaintingBinding.instance.imageCache.clearLiveImages();

          imageUrl = uploadedUrl;
        } else {
          _showMessage('Error al subir la imagen', isError: true);
        }
      }

      final updatedUser = AppUser(
          id: widget.user!.id,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          imageUrl: imageUrl,
          role: _selectedUserType ?? widget.user!.role,
          latitude: widget.user!.role == 'Productor' ? _latitude : null,
          longitude: widget.user!.role == 'Productor' ? _longitude : null
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(updatedUser.id)
          .set(updatedUser.toMap());

      await LocalStorageService.saveLoggedUser(updatedUser);

      if (mounted) {
        _showMessage('¡Cambios guardados exitosamente!');
        await Future.delayed(const Duration(milliseconds: 500));
        setState(() {
          _imageKey = UniqueKey();
        });

        Navigator.pop(context, updatedUser);
      }

    } catch (e) {
      if (mounted) {
        _showMessage('Error al guardar cambios: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _isImageUploading = false;
        });
      }
    }
  }

  InputDecoration _buildInputDecoration({String? labelText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: const Color(0xFF333333),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: greenColor, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[600]!, width: 1),
      ),
      errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 12),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
      ),
    );
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool isRequired = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: _buildInputDecoration(labelText: label),
        validator: (value) {
          if (isRequired && (value == null || value.trim().isEmpty)) {
            return 'Este campo es requerido';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildProfileImage() {
    final imageProvider = ImageUtils.getProviderFromFileOrUrl(
      localFile: _imageFile,
      imageUrl: _currentImageUrl,
    );

    return Center(
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: greenColor, width: 3),
            ),
            child: Stack(
              children: [
                CircleAvatar(
                  key: _imageKey,
                  radius: 60,
                  backgroundColor: Colors.grey[700],
                  backgroundImage: imageProvider,
                  child: imageProvider == null
                      ? const Icon(
                    Icons.person,
                    size: 60,
                    color: Colors.white54,
                  )
                      : null,
                ),
                if (_isImageUploading)
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.5),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: greenColor,
                        strokeWidth: 3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: InkWell(
              onTap: _isImageUploading ? null : _pickImage,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _isImageUploading ? Colors.grey : greenColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(
                  _isImageUploading ? Icons.hourglass_empty : Icons.camera_alt,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Editar Perfil', style: TextStyle(color: Colors.white)),
        backgroundColor: greenColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildProfileImage(),
              const SizedBox(height: 30),

              _buildEditableField(
                label: 'Nombre Completo',
                controller: _nameController,
                isRequired: true,
              ),

              _buildEditableField(
                label: 'Correo Electrónico',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                isRequired: true,
              ),

              _buildEditableField(
                label: 'Teléfono',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                isRequired: true,
              ),

              _buildEditableField(
                label: 'Dirección',
                controller: _addressController,
                maxLines: 2,
                isRequired: true,
              ),

              if (widget.user!.role == 'Productor') ...[
                LocationPickerWidget(
                    title: 'Ubicación de tu negocio',
                    isRequired: true,
                    initialLatitude: widget.user?.latitude,
                    initialLongitude: widget.user?.longitude,
                    onLocationChanged: _onLocationChanged
                )
              ],
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : () => _saveProfileChanges(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isUploading ? Colors.grey : greenColor,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 2,
                  ),
                  child: _isUploading
                      ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Guardando...',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ],
                  )
                      : const Text(
                    'Guardar Cambios',
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}