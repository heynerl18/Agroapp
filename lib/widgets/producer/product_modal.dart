import 'dart:io';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/models/producer/Product.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/widgets/producer/unit_selector_dialog.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:flutter/foundation.dart';

class ProductModal extends StatefulWidget {
  final Product? product;
  final List<String> categories;
  final AppUser currentUser;

  const ProductModal({
    super.key,
    this.product,
    required this.categories,
    required this.currentUser,
  });

  @override
  State<ProductModal> createState() => _ProductModalState();
}

class _ProductModalState extends State<ProductModal> {
  static const Color greenColor = AppTheme.primaryColor;

  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  File? _tempImageFile;
  String? _currentImageUrl;
  List<String> _selectedCategories = [];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  final List<String> unitTypes = ['Peso', 'Volumen', 'Empaque'];
  String? _selectedUnitType;
  String? _selectedUnit;

  final Map<String, List<String>> unitsByType = {
    'Peso': ['Kilogramo', 'Gramo', 'Quintal', 'Libra', 'Tonelada'],
    'Volumen': ['Litro', 'Mililitro', 'Galón'],
    'Empaque': ['Unidad', 'Caja', 'Saco', 'Bulto'],
  };

  bool _isSubmitting = false;
  bool _hasImageError = false;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      final p = widget.product!;
      _nameController.text = p.name;
      _descController.text = p.description;
      _priceController.text = p.price.toString();
      _selectedUnit = p.unit;
      _selectedCategories = p.category.split(',').map((e) => e.trim()).toList();
      _currentImageUrl = p.imageUrl;

      for (String type in unitTypes) {
        if (unitsByType[type]!.contains(_selectedUnit)) {
          _selectedUnitType = type;
          break;
        }
      }
    }
  }

  Future<void> _submitProduct() async {
    FocusScope.of(context).unfocus();
    bool formValid = _formKey.currentState!.validate();
    bool imageValid = true;

    if (_tempImageFile == null && _currentImageUrl == null) {
      imageValid = false;
      setState(() => _hasImageError = true);
    } else {
      setState(() => _hasImageError = false);
    }

    if (!formValid || !imageValid) return;

    setState(() => _isSubmitting = true);

    String? finalImageUrl = _currentImageUrl;

    if (_tempImageFile != null) {
      final imageUrl = await CloudinaryService.uploadImage(
        _tempImageFile!,
        folder: 'agroapp/products',
        publicId: widget.product?.id,
      );
      if (imageUrl != null) {
        finalImageUrl = imageUrl;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al subir imagen.', style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.redAccent,
            duration: Duration(seconds: 3),
          ),
        );
        setState(() => _isSubmitting = false);
        return;
      }
    }

    final String id = widget.product?.id ?? FirebaseStorageService.getNewId();

    final newProduct = Product(
      id: id,
      name: _nameController.text.trim(),
      description: _descController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      unit: _selectedUnit!,
      category: _selectedCategories.join(', '),
      imageUrl: finalImageUrl ?? '',
      producerEmail: widget.currentUser.email,
    );

    if (widget.product != null) {
      await FirebaseStorageService.updateProduct(newProduct);
    } else {
      await FirebaseStorageService.addProduct(newProduct);
    }

    if (mounted) Navigator.pop(context, {'product': newProduct, 'isEditing': widget.product != null});
  }

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _tempImageFile = File(picked.path);
        _currentImageUrl = null;
        _hasImageError = false; // Reset error when image is selected
      });
    }
  }

  InputDecoration _inputDecoration(String label, {String? prefix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.grey[800],
      errorStyle: const TextStyle(color: Colors.redAccent),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[700]!, width: 1),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: greenColor, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Colors.redAccent),
      ),
      prefixIcon: prefix != null
          ? Padding(
        padding: const EdgeInsets.only(left: 12, right: 8),
        child: Text(
          prefix,
          style: const TextStyle(
            color: greenColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      )
          : null,
      prefixIconConstraints: prefix != null
          ? const BoxConstraints(minWidth: 0, minHeight: 0)
          : null,
    );
  }

  Widget _buildField(TextEditingController textEditingController, String label, TextInputType type,
      {int maxLines = 1, String? prefix}) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Theme(
          data: Theme.of(context).copyWith(
            textSelectionTheme: TextSelectionThemeData(
              cursorColor: greenColor,
              selectionColor: greenColor.withOpacity(0.4),
              selectionHandleColor: greenColor,
            ),
          ),
          child: TextFormField(
            controller: textEditingController,
            maxLines: maxLines,
            keyboardType: type,
            validator: (val) =>
            val == null || val.trim().isEmpty ? 'Campo requerido' : null,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            decoration: _inputDecoration(label, prefix: prefix),
          ),
        )
    );
  }

  Future<void> _openUnitSelectorDialog() async {
    final result = await UnitSelectorDialog.show(
      context: context,
      selectedUnitType: _selectedUnitType,
      selectedUnit: _selectedUnit,
      unitTypes: unitTypes,
      unitsByType: unitsByType,
      primaryColor: greenColor,
    );

    if (result != null) {
      setState(() {
        _selectedUnitType = result['unitType'];
        _selectedUnit = result['unit'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.product != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEditing ? 'Editar Producto' : 'Añadir Producto',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),

            GestureDetector(
              onTap: _pickImage,
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _hasImageError ? Colors.redAccent : greenColor,
                        width: _hasImageError ? 4 : 3,
                      ),
                      boxShadow: _hasImageError
                          ? [
                        BoxShadow(
                          color: Colors.redAccent.withOpacity(0.5),
                          blurRadius: 8,
                          spreadRadius: 2,
                        )
                      ]
                          : null,
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey[700],
                      backgroundImage: _tempImageFile != null
                          ? FileImage(_tempImageFile!)
                          : (_currentImageUrl != null
                          ? NetworkImage(_currentImageUrl!)
                          : const AssetImage('assets/placeholder_product.png'))
                      as ImageProvider,
                      onBackgroundImageError: (e, s) {
                        if(kDebugMode){
                          debugPrint('Error cargando imagen de producto: $e');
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
                        color: greenColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            if (_hasImageError)
              Padding(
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
                    'Debes seleccionar una imagen',
                    style: TextStyle(color: Colors.redAccent, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            const SizedBox(height: 10),

            Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildField(_nameController, 'Nombre', TextInputType.text),
                  _buildField(_descController, 'Descripción', TextInputType.multiline, maxLines: 2),
                  _buildField(_priceController, 'Precio', TextInputType.number, prefix: 'L '),
                  const SizedBox(height: 10),
                  buildUnitSelectorField(),
                  const SizedBox(height: 10),

                  FormField<List<String>>(
                    initialValue: _selectedCategories,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (value) => value == null || value.isEmpty ? 'Selecciona al menos una categoría' : null,
                    builder: (FormFieldState<List<String>> state) {
                      final hasError = state.hasError;
                      final selected = state.value ?? [];

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final result = await _selectCategories(context, greenColor);
                              if (result != null) state.didChange(result);
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.grey[800],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: hasError ? Colors.redAccent : Colors.grey[700]!,
                                  width: hasError ? 2 : 1,
                                ),
                              ),
                              child: Text(
                                selected.isEmpty ? 'Selecciona categorías' : selected.join(', '),
                                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          if (hasError)
                            const Padding(
                              padding: EdgeInsets.only(top: 8.0, left: 12.0),
                              child: Text(
                                  'Selecciona al menos una categoría',
                                  style: TextStyle(color: Colors.redAccent, fontSize: 12)
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting ? null : () => Navigator.pop(context),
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
                      style: TextStyle(color: Colors.white.withOpacity(_isSubmitting ? 0.5 : 1.0)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitProduct,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: _isSubmitting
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
                        : Text(
                      isEditing ? 'Guardar Cambios' : 'Añadir',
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
    );
  }

  Widget buildUnitSelectorField() {
    return FormField<String>(
      initialValue: _selectedUnit,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) => value == null || value.isEmpty ? 'Debes seleccionar una unidad' : null,
      builder: (FormFieldState<String> state) {
        final hasError = state.hasError;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () async {
                await _openUnitSelectorDialog();
                state.didChange(_selectedUnit);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasError ? Colors.redAccent : Colors.grey[700]!,
                    width: hasError ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Icono según el tipo
                    if (_selectedUnitType != null) ...[
                      Text(
                        _selectedUnitType == 'Peso' ? '⚖️' :
                        _selectedUnitType == 'Volumen' ? '🥤' :
                        _selectedUnitType == 'Empaque' ? '📦' : '📐',
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(width: 8),
                    ],

                    Expanded(
                      child: Text(
                        _selectedUnit == null
                            ? 'Selecciona unidad de medida'
                            : '$_selectedUnit',
                        style: TextStyle(
                          color: _selectedUnit == null ? Colors.white60 : Colors.white,
                          fontWeight: _selectedUnit == null ? FontWeight.normal : FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),

                    // Chip con el tipo si está seleccionado
                    if (_selectedUnitType != null && _selectedUnit != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: greenColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: greenColor.withOpacity(0.5)),
                        ),
                        child: Text(
                          _selectedUnitType!,
                          style: const TextStyle(
                            color: greenColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_drop_down,
                      color: hasError ? Colors.redAccent : Colors.white60,
                    ),
                  ],
                ),
              ),
            ),
            if (hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                child: Text(
                  state.errorText!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<List<String>?> _selectCategories(BuildContext context, Color color) async {
    final selected = await showDialog<List<String>>(
      context: context,
      builder: (_) {
        final tempSelected = [..._selectedCategories];
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.grey[900],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              title: const Text('Selecciona categorías', style: TextStyle(color: Colors.white)),
              content: SizedBox(
                height: 120,
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    children: widget.categories.map((category) {
                      return CheckboxListTile(
                        value: tempSelected.contains(category),
                        onChanged: (bool? isChecked) {
                          setDialogState(() {
                            if (isChecked == true && !tempSelected.contains(category)) {
                              tempSelected.add(category);
                            } else {
                              tempSelected.remove(category);
                            }
                          });
                        },
                        activeColor: color,
                        checkColor: Colors.white,
                        title: Text(category, style: const TextStyle(color: Colors.white)),
                      );
                    }).toList(),
                  ),
                ),
              ),
              actions: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: color),
                  onPressed: () => Navigator.pop(context, tempSelected),
                  child: const Text('Aceptar', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected != null) {
      setState(() => _selectedCategories = selected);
    }

    return selected;
  }
}