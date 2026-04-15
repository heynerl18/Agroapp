import 'package:agroapp/constants/order_status.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/models/client/client_order.dart';
import 'package:agroapp/pages/client/upload_receipt_page.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:agroapp/theme/app_theme.dart';

class PendingOrdersPage extends StatefulWidget {
  const PendingOrdersPage({super.key});

  @override
  State<PendingOrdersPage> createState() => _PendingOrdersPageState();
}

class _PendingOrdersPageState extends State<PendingOrdersPage> {
  static const Color greenColor = AppTheme.primaryColor;

  List<ClientOrder> _pendingOrders = [];
  List<ClientOrder> _filteredOrders = [];
  final TextEditingController _searchController = TextEditingController();
  bool _loading = true;
  bool _showHint = true;

  String _formatCurrency(double amount) {
    if (amount >= 1000000) {
      return 'L ${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return 'L ${(amount / 1000).toStringAsFixed(1)}K';
    } else {
      return 'L ${amount.toStringAsFixed(2)}';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPendingOrders();
    _searchController.addListener(_filterOrders);

    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _showHint = false);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPendingOrders() async {
    setState(() => _loading = true);

    final AppUser? currentUser = await LocalStorageService.getLoggedUser();
    final String? clientEmail = currentUser?.email;

    if (clientEmail != null) {
      final orders = await FirebaseStorageService.fetchOrdersByClientEmailAndStatus(
        clientEmail,
        OrderStatus.pending,
      );

      setState(() {
        _pendingOrders = orders;
        _filteredOrders = orders;
        _loading = false;
      });
    }
  }

  void _filterOrders() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredOrders = _pendingOrders.where((order) {
        return order.productName.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _cancelOrder(ClientOrder order) async {
    try {
      setState(() => _loading = true);

      await FirebaseStorageService.updateOrderStatus(order.id, OrderStatus.cancelled);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pedido de ${order.productName} cancelado exitosamente',
                style: const TextStyle(color: Colors.white)),
            backgroundColor: greenColor,
            duration: Duration(seconds: 2),
          ),
        );
      }

      await _loadPendingOrders();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cancelar pedido: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      setState(() => _loading = false);
    }
  }

  Future<void> _showCancelOrderDialog(ClientOrder order, String displayUnit) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[850],
          title: const Text(
            '¿Cancelar pedido?',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estás a punto de cancelar:',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                '${order.productName} - ${order.quantity} $displayUnit x L ${order.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Esta acción no se puede deshacer.',
                style: TextStyle(color: Colors.redAccent),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Mantener',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              child: const Text(
                'Cancelar pedido',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _cancelOrder(order);
    }
  }

  Widget _buildHintBanner() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: _showHint ? null : 0,
      child: _showHint
          ? Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: greenColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: greenColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: greenColor, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Toca para subir recibo • Mantén presionado para cancelar',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            IconButton(
              onPressed: () => setState(() => _showHint = false),
              icon: const Icon(Icons.close, color: Colors.white54, size: 16),
              constraints: const BoxConstraints(),
              padding: EdgeInsets.zero,
            ),
          ],
        ),
      )
          : const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16.0, left: 8.0, right: 8.0, bottom: 8.0),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Buscar pedido...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              filled: true,
              fillColor: Colors.grey[800],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: greenColor, width: 2),
              ),
            ),
          ),
        ),

        // Hint banner
        _buildHintBanner(),

        Expanded(
          child: _loading
              ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: greenColor),
                SizedBox(height: 16),
                Text(
                  'Cargando pedidos pendientes...',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          )
              : _filteredOrders.isEmpty
              ? const Center(
            child: Text(
              'No hay pedidos pendientes',
              style: TextStyle(color: Colors.white70),
            ),
          )
              : ListView.builder(
            itemCount: _filteredOrders.length,
            itemBuilder: (context, index) {
              final order = _filteredOrders[index];
              final displayUnit = order.quantity > 1 ? '${order.unit}s' : order.unit;

              return Card(
                color: Colors.grey[850],
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Stack(
                    children: [
                      InkWell(
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UploadReceiptPage(order: order),
                            ),
                          );
                          if (result == true) {
                            _loadPendingOrders();
                          }
                        },
                        onLongPress: () {
                          HapticFeedback.vibrate();
                          _showCancelOrderDialog(order, displayUnit);
                        },
                        child: Row(
                          children: [
                            // Imagen del producto
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image(
                                image: ImageUtils.getImage(order.imageUrl),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Información del producto
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.productName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${order.quantity} $displayUnit',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'Precio unitario: L ${order.price.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            // Total y flecha
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Total',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    _formatCurrency(order.total),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                  const SizedBox(height: 4),
                                  const Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.white54,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}