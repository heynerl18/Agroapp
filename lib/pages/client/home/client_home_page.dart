import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/widgets/client/my_purchases_page.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/theme/app_theme.dart';

typedef OnMetricTap = void Function(int index);

class ClientHomePage extends StatefulWidget {
  final AppUser? user;
  final OnMetricTap onMetricTap;

  const ClientHomePage({super.key, required this.user, required this.onMetricTap});

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {

  static const String headerImageUrl = 'assets/banner-campo.jpg';
  static const Color greenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;
  // To design
  static const double headerImageHeight = 180.0;
  static const double borderRadius = 25.0;
  static const double overlayOffset = -20.0;
  static const double contentTopPadding = 30.0;
  static const double shadowBlurRadius = 8.0;
  static const double shadowOpacity = 0.08;
  static const double imageOverlayOpacity = 0.4;

  AppUser? get _currentUser => widget.user;

  double _totalSpent = 0;
  String _lastOrder = '-';

  @override
  void initState() {
    super.initState();
    _loadClientOrders();
  }

  Future<void> _loadClientOrders() async {
    if (_currentUser == null) return;

    final orders = await FirebaseStorageService.fetchOrdersByClientEmail(_currentUser!.email);

    if (orders.isEmpty) return;

    double total = 0;
    DateTime? lastDate;

    for (var order in orders) {
      total += order.total;

      final orderDate = DateTime.tryParse(order.date);
      if (orderDate != null) {
        if (lastDate == null || orderDate.isAfter(lastDate)) {
          lastDate = orderDate;
        }
      }
    }

    setState(() {
      _totalSpent = total;
      _lastOrder = lastDate != null
          ? _formatTimeSince(lastDate)
          : '-';
    });
  }

  String _formatTimeSince(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date).inDays;

    if (difference == 0) return 'Hoy';
    if (difference == 1) return 'Ayer';
    return 'Hace $difference días';
  }

  @override
  Widget build(BuildContext context) {
    final String userName = _currentUser?.name ?? 'Cliente';

    return Container(
      color: backGroundColor,
      child: Column(
        children: [
          _buildHeaderImage(),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: backGroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(borderRadius),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(shadowOpacity),
                    blurRadius: shadowBlurRadius,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              transform: Matrix4.translationValues(0, overlayOffset, 0),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16.0, contentTopPadding, 16.0, 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWelcomeSection(userName),
                    const SizedBox(height: 20),
                    _buildMetricsRow(),
                    const SizedBox(height: 30),
                    _buildSummaryCards(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderImage() {
    return ClipRRect(
      child: SizedBox(
        height: headerImageHeight,
        width: double.infinity,
        child: Stack(
          children: [
            Image.asset(
              headerImageUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) =>
                  Container(
                    height: headerImageHeight,
                    color: Colors.grey[800],
                    child: const Center(
                      child: Text(
                        'Imagen no encontrada',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
            ),
            // Overlay con opacidad
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(imageOverlayOpacity),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(String userName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '¡Hola, $userName!',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '🧺 Todo lo que buscás, directo del campo a tus manos.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildCustomMetricIcon(Icons.shopping_bag, 'Mis Compras', () {
          if (_currentUser != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MyPurchasesPage(user: _currentUser!),
              ),
            );
          }
        }),
        _buildMetricIcon(Icons.shopping_cart, 'Mis Pedidos', 4),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: _buildTotalCard('Total de Compras', 'L ${_totalSpent.toStringAsFixed(2)}'),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildTotalCard('Último Pedido', _lastOrder),
        ),
      ],
    );
  }

  Widget _buildMetricIcon(IconData icon, String label, int pageIndex) {
    return GestureDetector(
      onTap: () {
        if (pageIndex != -1) {
          widget.onMetricTap(pageIndex);
        }
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: greenColor, size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomMetricIcon(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: greenColor, size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}