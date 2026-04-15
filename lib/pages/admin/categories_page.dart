import 'package:agroapp/models/admin/category.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/widgets/admin/category_modal.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:agroapp/theme/app_theme.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {

  static const Color appGreenColor = AppTheme.primaryColor;
  static const Color backgroundColor = AppTheme.backgroundColor;
  final TextEditingController _searchController = TextEditingController();

  List<Category> _allCategories = [];
  List<Category> _filteredCategories = [];

  bool _isLoading = false;
  String? _deletingCategoryId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterCategories);
    _loadCategoriesFromFirebase();
  }

  void _setLoading(bool value) {
    if (mounted) {
      setState(() {
        _isLoading = value;
      });
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterCategories);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategoriesFromFirebase() async {
    _setLoading(true);
    try {
      final loaded = await FirebaseStorageService.fetchCategories();
      setState(() {
        _allCategories = loaded;
        _filterCategories();
      });
    } catch (e) {
      _showMessage('Error al cargar categorías: $e', isError: true);
    } finally {
      _setLoading(false);
    }
  }

  void _deleteCategory(String categoryId, String imageUrl) async {
    setState(() {
      _deletingCategoryId = categoryId;
    });

    try{
      await FirebaseStorageService.deleteCategory(categoryId);
      if (imageUrl.startsWith('http') && imageUrl.contains('cloudinary.com')) {
        final publicId = CloudinaryService.extractPublicId(imageUrl);
        if (publicId != null) {
          await CloudinaryService.deleteImage(publicId);
        }
      }
      _showMessage('Categoría eliminada con éxito');
      await _loadCategoriesFromFirebase();
    } catch(e){
      _showMessage('Error al eliminar categoría: $e', isError: true);
    } finally {
      setState(() {
        _deletingCategoryId = null;
      });
    }
  }

  void _filterCategories() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredCategories = _allCategories.where((category) {
        final name = category.name.toLowerCase();
        return name.contains(query);
      }).toList();
    });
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

  void _showDeleteConfirmationDialog(String categoryId, String categoryName, String imageUrl) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[850],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          title: const Text('Confirmar Eliminación', style: TextStyle(color: Colors.white)),
          content: Text(
            '¿Estás seguro de que quieres eliminar la categoría "$categoryName"? Esta acción no se puede deshacer.',
            style: const TextStyle(color: Colors.white70),
          ),
          actionsPadding: const EdgeInsets.only(bottom: 20, left: 10, right: 10),
          actions: <Widget>[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _deleteCategory(categoryId, imageUrl);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _showCategoryModal({Category? category}) async {
    final bool isEditing = category != null;
    final result = await showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => CategoryModal(category: category),
    );
    if (result != null) {
      _loadCategoriesFromFirebase();
      _showMessage(isEditing ? 'Categoría actualizada con éxito!' : 'Categoría agregada con éxito!');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar categoría',
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () => _searchController.clear(),
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.grey[800],
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide.none
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: appGreenColor, width: 2),
                  ),
                ),
                style: const TextStyle(color: Colors.white),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: appGreenColor),
                    SizedBox(height: 16),
                    Text(
                      'Cargando categorías...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              )
                  : _filteredCategories.isEmpty && _searchController.text.isEmpty
                  ? const Center(
                child: Text(
                  'No hay categorías. ¡Añade una!',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              )
                  : _filteredCategories.isEmpty
                  ? const Center(
                child: Text(
                  'No se encontraron categorías.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              )
                  : GridView.builder(
                padding: const EdgeInsets.all(16.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10.0,
                  mainAxisSpacing: 10.0,
                  childAspectRatio: 0.9,
                ),
                itemCount: _filteredCategories.length,
                itemBuilder: (context, index) {
                  final category = _filteredCategories[index];
                  final bool isNetworkImage = category.imageUrl.startsWith('http');
                  final bool isDeletingThisCategory = _deletingCategoryId == category.id;

                  return Card(
                    color: Colors.grey[850],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: isDeletingThisCategory ? null : () => _showCategoryModal(category: category),
                                child: isNetworkImage
                                    ? Image.network(
                                  category.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => const Center(child: Icon(Icons.broken_image, color: Colors.white, size: 40)),
                                )
                                    : (category.imageUrl.isNotEmpty
                                    ? Image.file(
                                  File(category.imageUrl),
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => const Center(child: Icon(Icons.broken_image, color: Colors.white, size: 40)),
                                )
                                    : const Center(child: Icon(Icons.image_not_supported, color: Colors.white, size: 40))),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                category.name,
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),

                        // Indicador de carga por elemento
                        if (isDeletingThisCategory)
                          Container(
                            color: Colors.black54,
                            child: const Center(
                              child: CircularProgressIndicator(color: appGreenColor),
                            ),
                          ),

                        // Botón de menú
                        Positioned(
                          top: 0,
                          right: 0,
                          child: PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: Colors.black38),
                            color: Colors.grey[800],
                            onSelected: (value) {
                              if (value == 'edit') {
                                _showCategoryModal(category: category);
                              } else if (value == 'delete') {
                                _showDeleteConfirmationDialog(category.id, category.name, category.imageUrl);
                              }
                            },
                            itemBuilder: (BuildContext context) => [
                              const PopupMenuItem<String>(value: 'edit', child: Text('Editar', style: TextStyle(color: Colors.white))),
                              const PopupMenuItem<String>(value: 'delete', child: Text('Borrar', style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        Positioned(
          bottom: 16.0,
          right: 16.0,
          child: FloatingActionButton.extended(
            onPressed: () => _showCategoryModal(),
            backgroundColor: appGreenColor,
            label: const Text('Agregar', style: TextStyle(color: Colors.white)),
            icon: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ],
    );
  }
}