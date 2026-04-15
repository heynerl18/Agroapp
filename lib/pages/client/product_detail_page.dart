import 'package:agroapp/constants/order_status.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/models/client/client_order.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/widgets/client/purchase_modal.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/models/producer/Product.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:geocoding/geocoding.dart';

class ProductDetailPage extends StatefulWidget {
  final Product product;

  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const Color greenColor = AppTheme.primaryColor;

  Map<String, double>? _producerLocation;
  String? _locationAddress;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _loadProducerLocation();
  }

  Future<void> _loadProducerLocation() async {
    try {
      final location = await FirebaseStorageService.getProducerLocationByEmail(widget.product.producerEmail);
      if(location != null) {
        final address = await _getAddressFromCoordinates(
          location['latitude']!,
          location['longitude']!,
        );

        setState(() {
          _producerLocation = location;
          _locationAddress = address;
          _isLoadingLocation = false;
        });
      } else {
        setState(() {
          _isLoadingLocation = false;
        });
      }

    } catch (e) {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  Future<String?> _getAddressFromCoordinates(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;

        final country = placemark.country ?? '';
        final administrativeArea = placemark.administrativeArea ?? placemark.subAdministrativeArea ?? '';

        if (country.isNotEmpty && administrativeArea.isNotEmpty) {
          return '$country, $administrativeArea';
        } else if (country.isNotEmpty) {
          return country;
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _openInMaps() async {
    if (_producerLocation == null) return;

    final lat = _producerLocation!['latitude']!;
    final lng = _producerLocation!['longitude']!;
    final url = 'https://maps.google.com/?q=$lat,$lng&z=15';

    try {
      await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      if(mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo abrir el mapa', style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.redAccent,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Widget _buildLocationRow() {
    if (_isLoadingLocation) {
      return _buildInfoRow(Icons.location_searching, "Ubicación", "Cargando...");
    }

    if (_producerLocation == null) {
      return _buildInfoRow(Icons.location_off, "Ubicación", "No disponible");
    }

    return GestureDetector(
      onTap: _openInMaps,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_on, color: Colors.white54, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Ubicación",
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                const SizedBox(height: 2),
                if (_locationAddress != null) ...[
                  Text(
                    _locationAddress!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Ver en mapa",
                        style: TextStyle(
                          color: greenColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.open_in_new,
                      color: greenColor,
                      size: 18,
                    ),
                  ],
                ),
              ],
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
        backgroundColor: greenColor,
        title: Text(widget.product.name, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image(
                image: ImageUtils.getImage(widget.product.imageUrl),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),

            Text(
              widget.product.category.toUpperCase(),
              style: const TextStyle(
                color: greenColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),

            Text(
              widget.product.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              widget.product.description,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 12),
            const Divider(color: Colors.white24),
            const SizedBox(height: 12),

            _buildInfoRow(Icons.category, "Categoría", widget.product.category),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.price_change, "Precio", 'L ${widget.product.price.toStringAsFixed(0)}'),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.person, "Productor", widget.product.producerEmail),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.scale, "Unidad", widget.product.unit),
            const SizedBox(height: 12),
            _buildLocationRow(),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: greenColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
                label: const Text(
                  "Comprar",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  final quantity = await showModalBottomSheet<int>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.grey[900],
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (context) => PurchaseModal(productName: widget.product.name, unit: widget.product.unit),
                  );

                  final AppUser? currentUser = await LocalStorageService.getLoggedUser();
                  final String? clientEmail  = currentUser?.email;
                  final String? clientPhone  = currentUser?.phone;

                  if (quantity != null && quantity > 0) {

                    final newOrder = ClientOrder(
                      id: const Uuid().v4(),
                      clientEmail: clientEmail ?? 'Sin email',
                      clientPhone: clientPhone ?? 'Sin teléfono',
                      productId: widget.product.id,
                      quantity: quantity,
                      unit: widget.product.unit,
                      date: DateTime.now().toIso8601String(),
                      productName: widget.product.name,
                      price: widget.product.price,
                      imageUrl: widget.product.imageUrl,
                      total: widget.product.price * quantity,
                      producerEmail: widget.product.producerEmail,
                      status: OrderStatus.pending,
                    );

                    final displayUnit = quantity > 1 ? '${widget.product.unit}s' : widget.product.unit;

                    await FirebaseStorageService.saveOrder(newOrder);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Agregado $quantity $displayUnit de ${widget.product.name}(s) al pedido.',
                          style: const TextStyle(color: Colors.white),
                        ),
                        backgroundColor: greenColor,
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white54, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}