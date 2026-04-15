import 'package:flutter/material.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/theme/app_theme.dart';

typedef OnMetricTap = void Function(int index);

class ProducerHomePage extends StatefulWidget {
  final AppUser? user;
  final OnMetricTap onMetricTap;

  const ProducerHomePage({
    super.key,
    required this.user,
    required this.onMetricTap,
  });

  @override
  State<ProducerHomePage> createState() => _ProducerHomePageState();
}

class _ProducerHomePageState extends State<ProducerHomePage> {

  static const Color greenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;
  static const String headerImageUrl = 'assets/producer-background.jpg';

  // To design
  static const double headerImageHeight = 200.0;
  static const double borderRadius = 25.0;
  static const double overlayOffset = -20.0;
  static const double contentTopPadding = 30.0;
  static const double shadowBlurRadius = 8.0;
  static const double shadowOpacity = 0.08;
  static const double imageOverlayOpacity = 0.4;

  AppUser? get _currentUser => widget.user;

  @override
  Widget build(BuildContext context) {
    final String producerName = _currentUser?.name ?? 'Productor';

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
                    _buildWelcomeSection(producerName),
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
            // Imagen de fondo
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

  Widget _buildWelcomeSection(String producerName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '¡Hola, $producerName!',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '🚜 Gestiona tus productos y ventas desde el campo.',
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
        _buildMetricIcon(Icons.grid_on, 'Productos', 2),
        _buildMetricIcon(Icons.receipt, 'Ventas', 3),
        _buildMetricIcon(Icons.shopping_cart_checkout, 'Pedidos', 4),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: _buildTotalCard('Total anual', 'L 45,432'),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildTotalCard('Total mensual', 'L 3,786'),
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

  Widget _buildTotalCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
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