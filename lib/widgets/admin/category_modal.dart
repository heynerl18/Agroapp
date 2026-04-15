import 'dart:io';
import 'package:agroapp/models/admin/category.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:flutter/foundation.dart' hide Category;

class CategoryModal extends StatefulWidget {
  final Category? category; // null = new category

  const CategoryModal({super.key, this.category});

  @override
  State<CategoryModal> createState() => _CategoryModalState();
}

class _CategoryModalState extends State<CategoryModal> {
  static const Color appGreenColor = AppTheme.primaryColor;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  XFile? _newImage;

  late TextEditingController _nameCtrl;

  bool _loading = false;
  bool _hasImageError = false;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _newImage = picked;
        _hasImageError = false;
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: Colors.white)),
          backgroundColor: isError ? Colors.redAccent : appGreenColor,
          duration: Duration(seconds: isError ? 3 : 2),
        ),
      );
    }
  }

  Future<void> _save() async {

    FocusScope.of(context).unfocus();
    bool formValid = _formKey.currentState!.validate();

    bool imageValid = true;
    if (_newImage == null && widget.category == null) {
      imageValid = false;
      setState(() => _hasImageError = true);
    } else {
      setState(() => _hasImageError = false);
    }

    if (!formValid || !imageValid) return;

    setState(() => _loading = true);

    try {
      final name = _nameCtrl.text.trim();
      String imageUrl = widget.category?.imageUrl ?? '';

      // Si se seleccionó una nueva imagen o es una nueva categoría
      if (_newImage != null) {
        final file = File(_newImage!.path);
        final uploadedUrl = await CloudinaryService.uploadImage(
          file,
          folder: 'agroapp/categories',
          publicId: name.toLowerCase().replaceAll(' ', '_'),
        );

        if (uploadedUrl != null) {
          imageUrl = uploadedUrl;
        } else {
          _showMessage('Error al subir la imagen.', isError: true);
          setState(() => _loading = false);
          return;
        }
      } else if (widget.category == null) {
        _showMessage('Debes seleccionar una imagen.', isError: true);
        setState(() => _loading = false);
        return;
      }

      Category category;
      if (widget.category == null) {
        // Add
        await FirebaseStorageService.addCategory(name, imageUrl);
        category = Category(id: '', name: name, imageUrl: imageUrl);
      } else {
        // Update
        await FirebaseStorageService.updateCategory(widget.category!.id, name, imageUrl);
        category = Category(id: widget.category!.id, name: name, imageUrl: imageUrl);
      }

      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) Navigator.pop(context, category);

    } catch (e) {
      _showMessage('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _hasImageError ? Colors.redAccent : appGreenColor,
                width: _hasImageError ? 4 : 3,
              ),
              boxShadow: _hasImageError ? [
                BoxShadow(
                  color: Colors.redAccent.withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 2,
                )
              ] : null,
            ),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: Colors.grey[700],
              backgroundImage: _newImage != null
                  ? FileImage(File(_newImage!.path))
                  : (widget.category?.imageUrl != null && widget.category!.imageUrl.isNotEmpty
                  ? (widget.category!.imageUrl.startsWith('http')
                  ? NetworkImage(widget.category!.imageUrl)
                  : FileImage(File(widget.category!.imageUrl))) as ImageProvider
                  : const AssetImage('assets/placeholder_category.png')),
              onBackgroundImageError: (e, s) {
                if(kDebugMode){
                  debugPrint('Error cargando imagen de categoría: $e');
                }
              }
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: appGreenColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageErrorMessage() {
    if (!_hasImageError) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.1),
          border: Border.all(color: Colors.redAccent, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Debes seleccionar una imagen para la categoría',
          style: TextStyle(color: Colors.redAccent, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ),
    );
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
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[700],
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Text(
                    widget.category == null ? 'Añadir Categoría' : 'Editar Categoría',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 20),

                  // Avatar circular con borde y cámara
                  _buildImagePicker(),
                  _buildImageErrorMessage(),
                  const SizedBox(height: 20),

                  // Campo de nombre con validación
                  TextFormField(
                    controller: _nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Este campo es requerido';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Nombre de la Categoría',
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.grey[800],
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
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Botones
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
                              ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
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
                              : Text(
                            widget.category == null ? 'Añadir' : 'Guardar Cambios',
                            style: const TextStyle(fontSize: 16, color: Colors.white),
                          ),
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
}