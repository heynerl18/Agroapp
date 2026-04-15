import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';

class AdminHomePage extends StatefulWidget {
  final VoidCallback onManageCategories;
  final VoidCallback onManageUsers;
  final AppUser? user;

  const AdminHomePage({
    super.key,
    required this.onManageCategories,
    required this.onManageUsers,
    required this.user
  });

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {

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

  int _userCount = 0;
  int _producerCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUserCount();
  }

  Future<void> _loadUserCount() async {
    final totalUsers = await FirebaseStorageService.getTotalUserCount();
    final producers = await FirebaseStorageService.getProducerCount();
    setState(() {
      _userCount = totalUsers;
      _producerCount = producers;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                    _buildWelcomeSection(),
                    const SizedBox(height: 20),
                    _buildMetricsRow(),
                    const SizedBox(height: 30),
                    _buildQuickActionsSection(),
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

  Widget _buildWelcomeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bienvenido, ${widget.user?.name ?? 'Admin'}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '⚙️ Controla los datos de tu app desde aquí.',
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
      children: [
        Expanded(
          child: _buildAdminMetricCard(Icons.group, 'Usuarios', '$_userCount'),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildAdminMetricCard(Icons.store, 'Productores', '$_producerCount'),
        ),
      ],
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Acciones Rápidas',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.2,
          children: [
            _buildDashboardCard(
              title: 'Categorías',
              icon: Icons.category,
              onTap: widget.onManageCategories,
            ),
            _buildDashboardCard(
              title: 'Usuarios',
              icon: Icons.people,
              onTap: widget.onManageUsers,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdminMetricCard(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: greenColor, size: 24),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCard({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.grey[850],
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: greenColor, size: 40),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}