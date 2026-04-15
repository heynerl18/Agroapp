import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/models/producer/Product.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/widgets/producer/product_modal.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  List<String> _categories = [];

  bool _isLoading = false;
  String? _deletingProductId;

  static const Color appGreenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterProducts);
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterProducts);
    _searchController.dispose();
    super.dispose();
  }

  void _setLoading(bool value) {
    if (mounted) {
      setState(() {
        _isLoading = value;
      });
    }
  }

  Future<void> _loadInitialData() async {
    _setLoading(true);
    await Future.wait([
      _loadCategories(),
      _loadProductsFromFirebase(),
    ]);
    _setLoading(false);
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await FirebaseStorageService.fetchCategoryNames();
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      _showMessage('Error al cargar categorías: $e');
    }
  }

  Future<void> _loadProductsFromFirebase() async {
    try {
      final AppUser? user = await LocalStorageService.getLoggedUser();
      if (user == null) return;

      final products = await FirebaseStorageService.fetchProductsByProducer(user.email);

      setState(() {
        _allProducts = products;
        _filterProducts();
      });
    } catch (e) {
      _showMessage('Error al cargar productos: $e', isError: true);
    }
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredProducts = _allProducts.where((product) {
        final name = product.name.toLowerCase();
        final description = product.description.toLowerCase();
        final category = product.category.toLowerCase();
        return name.contains(query) ||
            description.contains(query) ||
            category.contains(query);
      }).toList();
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(color: Colors.white)),
          backgroundColor: isError ? Colors.redAccent : appGreenColor,
          duration: Duration(seconds: isError ? 3 : 2),
        ),
      );
    }
  }

  Future<void> _showProductModal({Product? product}) async {
    final currentUser = await LocalStorageService.getLoggedUser();
    if (currentUser == null) return;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ProductModal(
        product: product,
        categories: _categories,
        currentUser: currentUser,
      ),
    );

    if (result != null) {
      final isEditing = result['isEditing'] as bool;
      _showMessage(isEditing ? '¡Producto actualizado!' : '¡Producto añadido!');
      await _loadProductsFromFirebase();
    }
  }

  void _showDeleteConfirmationDialog(Product product) {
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
            '¿Estás seguro de que quieres eliminar el producto "${product.name}"? Esta acción no se puede deshacer.',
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
                      _deleteProduct(product);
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

  Future<void> _deleteProduct(Product product) async {
    setState(() {
      _deletingProductId = product.id;
    });

    try {
      await FirebaseStorageService.deleteProduct(product);
      _showMessage('Producto eliminado con éxito');
      await _loadProductsFromFirebase();
    } catch (e) {
      _showMessage('Error al eliminar producto: $e', isError: true);
    } finally {
      setState(() {
        _deletingProductId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.backgroundColor,
      child: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Buscar producto',
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white70),
                      onPressed: () {
                        _searchController.clear();
                        _filterProducts();
                      },
                    )
                        : null,
                    filled: true,
                    fillColor: Colors.grey[800],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: appGreenColor, width: 2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _filteredProducts.isEmpty && !_isLoading
                    ? Center(
                  child: Text(
                    _searchController.text.isEmpty
                        ? 'No hay productos. ¡Añade uno!'
                        : 'No se encontraron productos.',
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                )
                    : GridView.builder(
                  padding: const EdgeInsets.all(16.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10.0,
                    mainAxisSpacing: 10.0,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: _filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = _filteredProducts[index];
                    final bool isDeletingThisProduct = _deletingProductId == product.id;

                    ImageProvider<Object> productImage;

                    if (product.imageUrl.startsWith('http')) {
                      productImage = NetworkImage(product.imageUrl);
                    } else {
                      productImage = const AssetImage('assets/product_placeholder.png');
                    }

                    return Card(
                      color: AppTheme.cardColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0)),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          InkWell(
                            onTap: isDeletingThisProduct ? null : () => _showProductModal(product: product),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(10.0)),
                                    child: Image(
                                      image: productImage,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      errorBuilder: (c, e, s) => Container(
                                        color: Colors.grey[700],
                                        child: const Center(
                                          child: Icon(Icons.broken_image,
                                              color: Colors.white, size: 40),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'L ${product.price.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: appGreenColor,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        product.name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        product.category,
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Indicador de carga por elemento durante eliminación
                          if (isDeletingThisProduct)
                            Container(
                              color: Colors.black54,
                              child: const Center(
                                child: CircularProgressIndicator(color: appGreenColor),
                              ),
                            ),

                          // Menú de opciones
                          if (!isDeletingThisProduct)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert, color: Colors.white70),
                                color: Colors.grey[800],
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showProductModal(product: product);
                                  } else if (value == 'delete') {
                                    _showDeleteConfirmationDialog(product);
                                  }
                                },
                                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                  const PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Text('Editar', style: TextStyle(color: Colors.white)),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'delete',
                                    child: Text('Borrar', style: TextStyle(color: Colors.red)),
                                  ),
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
            bottom: 20,
            right: 20,
            child: FloatingActionButton.extended(
              onPressed: () => _showProductModal(),
              backgroundColor: appGreenColor,
              label: const Text('Agregar', style: TextStyle(color: Colors.white)),
              icon: const Icon(Icons.add, color: Colors.white),
            ),
          ),

          // Loading overlay general
          if (_isLoading)
            Container(
              color: backGroundColor,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: appGreenColor),
                    SizedBox(height: 16),
                    Text(
                      'Cargando productos...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}