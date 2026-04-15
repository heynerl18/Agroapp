import 'package:flutter/material.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/theme/app_theme.dart';

class MyPurchasesPage extends StatefulWidget {
  final AppUser user;

  const MyPurchasesPage({super.key, required this.user});

  @override
  State<MyPurchasesPage> createState() => _MyPurchasesPageState();
}

class _MyPurchasesPageState extends State<MyPurchasesPage> {
  static const Color greenColor = AppTheme.primaryColor;

  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _summary = [];
  List<Map<String, dynamic>> _filteredSummary = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
    _searchController.addListener(_filterSummary);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterSummary);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSummary() async {
    final data = await FirebaseStorageService.getPurchasesSummaryByClient(widget.user.email);
    if (mounted) {
      setState(() {
        _summary = data;
        _filteredSummary = List.from(data);
        _loading = false;
      });
    }
  }

  void _filterSummary() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredSummary = _summary.where((item) {
        final name = (item['productName'] ?? '').toLowerCase();
        return name.contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Mis Compras'),
        backgroundColor: AppTheme.primaryColor,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.only(top: 16.0, left: 8.0, right: 8.0, bottom: 8.0),
        child: Column(
          children: [
            // 🔍 Search Bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar mis compras...',
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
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
            const SizedBox(height: 16),

            // 🛍 List of Purchases
            _filteredSummary.isEmpty
                ? const Expanded(
              child: Center(
                child: Text('No hay productos comprados.',
                    style: TextStyle(color: Colors.white70)),
              ),
            )
                : Expanded(
              child: ListView.separated(
                itemCount: _filteredSummary.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, index) {
                  final item = _filteredSummary[index];
                  return _buildProductCard(item);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> item) {

    final unitFinal = item['quantity'] > 1
        ? '${item['unit']}s'
        : item['unit'];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              item['imageUrl'],
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 60,
                height: 60,
                color: Colors.grey,
                child: const Icon(Icons.broken_image, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName'],
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cantidad: ${item['quantity']} $unitFinal',
                  style: const TextStyle(color: Colors.white70),
                ),
                Text(
                  'Total: L ${item['total'].toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
