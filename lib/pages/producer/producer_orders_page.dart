import 'package:agroapp/constants/order_status.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/models/client/client_order.dart';
import 'package:agroapp/pages/producer/order_detail_page.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:agroapp/theme/app_theme.dart';

class ProducerOrdersPage extends StatefulWidget {
  const ProducerOrdersPage({super.key});

  @override
  State<ProducerOrdersPage> createState() => _ProducerOrdersPageState();
}

class _ProducerOrdersPageState extends State<ProducerOrdersPage> with SingleTickerProviderStateMixin {
  static const Color greenColor = AppTheme.primaryColor;

  late TabController _tabController;
  List<ClientOrder> _orders = [];
  bool _loading = true;

  final TextEditingController _inProgressSearchController = TextEditingController();
  final TextEditingController _acceptedSearchController = TextEditingController();
  final TextEditingController _rejectedSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOrders();

    _inProgressSearchController.addListener(() => setState(() {}));
    _acceptedSearchController.addListener(() => setState(() {}));
    _rejectedSearchController.addListener(() => setState(() {}));
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);

    final AppUser? user = await LocalStorageService.getLoggedUser();

    if (user == null) {
      setState(() {
        _orders = [];
        _loading = false;
      });
      return;
    }

    final allOrders = await FirebaseStorageService.fetchOrdersByStatusAndProducerEmail(
        status: OrderStatus.paymentSent,
        producerEmail: user.email
    );

    setState(() {
      _orders = allOrders;
      _loading = false;
    });
  }

  Future<void> _refreshOrdersAfterDetail() async {
    await _loadOrders();
  }

  List<ClientOrder> _getOrdersByStatus(String producerStatus) {
    return _orders.where((order) => order.producerStatus == producerStatus).toList();
  }

  List<ClientOrder> _getFilteredOrdersByStatus(String producerStatus, String searchQuery) {
    final orders = _getOrdersByStatus(producerStatus);
    if (searchQuery.isEmpty) return orders;

    return orders.where((order) {
      return order.productName.toLowerCase().contains(searchQuery.toLowerCase()) ||
          order.clientEmail.toLowerCase().contains(searchQuery.toLowerCase()) ||
          'L ${order.total.toStringAsFixed(2)}'.contains(searchQuery);
    }).toList();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Aceptado':
        return Colors.greenAccent;
      case 'Rechazado':
        return Colors.redAccent;
      default:
        return Colors.orangeAccent;
    }
  }

  Widget _buildSearchField(TextEditingController controller, String hintText) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, left: 8.0, right: 8.0, bottom: 8.0),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIcon: const Icon(Icons.search, color: Colors.white54),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.clear, color: Colors.white54),
            onPressed: () => controller.clear(),
          )
              : null,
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
    );
  }

  Widget _buildOrdersList(List<ClientOrder> orders, {bool clickable = false}) {
    if (orders.isEmpty) {
      return const Center(
        child: Text(
          'No hay pedidos',
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        final unitFinal = order.quantity > 1
            ? '${order.unit}s'
            : order.unit;
        return Card(
          color: AppTheme.cardColor,
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: clickable
                ? () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderDetailPage(order: order),
                ),
              );
              if (result == true) _refreshOrdersAfterDetail();
            }
                : null,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(order.productName,
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('Cantidad: ${order.quantity} $unitFinal',
                                style: const TextStyle(color: Colors.white70)),
                            Text('Total: L ${order.total.toStringAsFixed(2)}',
                                style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 4),
                            Text('Cliente: ${order.clientEmail}',
                                style: const TextStyle(color: Colors.white60, fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(order.producerStatus ?? ''),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          order.producerStatus ?? '',
                          style: const TextStyle(color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                  if (clickable)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Toca para gestionar',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.touch_app, color: Colors.white54, size: 14),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabContent(String status, TextEditingController searchController, String searchHint, {bool clickable = false}) {
    final filteredOrders = _getFilteredOrdersByStatus(status, searchController.text);

    return Column(
      children: [
        _buildSearchField(searchController, searchHint),
        Expanded(
          child: _buildOrdersList(filteredOrders, clickable: clickable),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: AppTheme.backgroundColor,
          child: TabBar(
            controller: _tabController,
            indicatorColor: greenColor,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('En Proceso', style: TextStyle(fontSize: 15)),
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.orangeAccent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_getOrdersByStatus(OrderStatus.inProgress).length}',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Tab(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Aceptados', style: TextStyle(fontSize: 15)),
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_getOrdersByStatus(OrderStatus.accepted).length}',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Tab(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Rechazados', style: TextStyle(fontSize: 15)),
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_getOrdersByStatus(OrderStatus.rejected).length}',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: greenColor),
                SizedBox(height: 16),
                Text(
                  'Cargando pedidos...',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          )
              : TabBarView(
            controller: _tabController,
            children: [
              _buildTabContent(
                OrderStatus.inProgress,
                _inProgressSearchController,
                'Buscar en pedidos pendientes...',
                clickable: true,
              ),
              _buildTabContent(
                OrderStatus.accepted,
                _acceptedSearchController,
                'Buscar en pedidos aceptados...',
              ),
              _buildTabContent(
                OrderStatus.rejected,
                _rejectedSearchController,
                'Buscar en pedidos rechazados...',
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _inProgressSearchController.dispose();
    _acceptedSearchController.dispose();
    _rejectedSearchController.dispose();
    super.dispose();
  }
}