import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {

  static const Color greenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;
  static const String headerImageUrl = 'assets/tomates.jpg';

  // To design
  static const double headerImageHeight = 350.0;
  static const double borderRadius = 25.0;
  static const double overlayOffset = -20.0;
  static const double contentTopPadding = 30.0;
  static const double shadowBlurRadius = 8.0;
  static const double shadowOpacity = 0.08;
  static const double imageOverlayOpacity = 0.6;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backGroundColor,
      body: Container(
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
                  padding: const EdgeInsets.fromLTRB(24.0, contentTopPadding, 24.0, 32.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWelcomeSection(),
                      const SizedBox(height: 20),
                      _buildDescriptionSection(),
                      const SizedBox(height: 40),
                      _buildContinueButton(context),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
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
        const Text(
          'Bienvenido usuario',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '🌱 Del campo a tu mesa, conectando productores y consumidores.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Esta app está pensada para productores y clientes por igual. Le deseamos una grata experiencia e '
            'independientemente de su motivo de visita pueda disfrutar de esta herramienta.',
        style: TextStyle(
          color: Colors.white70,
          fontSize: 15,
          height: 1.5,
        ),
        textAlign: TextAlign.justify,
      ),
    );
  }

  Widget _buildContinueButton(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () {
          Navigator.pushNamed(context, '/login');
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: greenColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: greenColor.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Continuar',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward,
                  color: greenColor,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}