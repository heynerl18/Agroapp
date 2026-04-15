import 'package:agroapp/models/producer/Product.dart';
import 'package:agroapp/pages/client/product_detail_page.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:agroapp/theme/app_theme.dart';

class ProductsByCategoryPage extends StatefulWidget {
  final String categoryName;

  const ProductsByCategoryPage({super.key, required this.categoryName});

  @override
  State<ProductsByCategoryPage> createState() => _ProductsByCategoryPageState();
}

class _ProductsByCategoryPageState extends State<ProductsByCategoryPage> {
  static const Color greenColor = AppTheme.primaryColor;

  final TextEditingController _searchController = TextEditingController();
  List<Product> _originalProducts = [];
  List<Product> _filteredProducts = [];

  @override
  void initState() {
    super.initState();
    _loadProductsForCategory();
    _searchController.addListener(_filterProducts);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterProducts);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProductsForCategory() async {
    final allProducts = await FirebaseStorageService.fetchProducts();

    final filtered = allProducts.where((p) {
      final categories = p.category.split(',').map((e) => e.trim().toLowerCase()).toList();
      return categories.contains(widget.categoryName.toLowerCase());
    }).toList();

    setState(() {
      _originalProducts = filtered;
      _filteredProducts = List.from(filtered);
    });
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      _filteredProducts = _originalProducts.where((product) {
        final name = product.name.toLowerCase();
        final description = product.description.toLowerCase();
        final price = product.price.toString().toLowerCase();

        return name.contains(query) ||
            description.contains(query) ||
            price.contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: greenColor,
        title: Text(widget.categoryName, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // Buscador
          Padding(
            padding: const EdgeInsets.only(top: 16.0, left: 8.0, right: 8.0, bottom: 8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar producto...',
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                    _filterProducts();
                  },
                )
                    : null,
                filled: true,
                fillColor: Colors.grey[800],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: greenColor, width: 2),
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 16.0, right: 16.0, bottom: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '¿Qué productos deseas comprar hoy?',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _filteredProducts.isEmpty
                ? const Center(
              child: Text(
                "No hay productos en esta categoría",
                style: TextStyle(color: Colors.white),
              ),
            )
                : ListView.builder(
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                return Column(
                  children: [
                    ListTile(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailPage(product: product),
                          ),
                        );
                      },
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image(
                          image: ImageUtils.getImage(product.imageUrl),
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'L ${product.price.toInt()}',
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            product.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        product.description,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: Colors.white54),
                    ),
                    const Divider(
                      color: Colors.white54,
                      indent: 16,
                      endIndent: 16,
                      thickness: 0.5,
                      height: 0,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
