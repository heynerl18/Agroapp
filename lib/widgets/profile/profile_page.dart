import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/foundation.dart';

class ProfilePage extends StatefulWidget {
  final AppUser user;

  const ProfilePage({super.key, required this.user});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {

  static const Color textColor = AppTheme.textColor;
  static const Color labelColor = AppTheme.labelColor;

  Map<String, double>? _userLocation;
  String? _locationAddress;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.user.latitude != oldWidget.user.latitude || widget.user.longitude != oldWidget.user.longitude) {
      _loadUserLocation();
    }
  }

  Future<void> _loadUserLocation() async {
    try {

      final location = await FirebaseStorageService.getProducerLocationByEmail(
        widget.user.email,
        role: widget.user.role
      );

      if(location != null) {
        final address = await _getAddressFromCoordinates(
          location['latitude']!,
          location['longitude']!,
        );

        setState(() {
          _userLocation = location;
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

  Widget _buildLocationRow() {
    if (_isLoadingLocation) {
      return _buildInfoRow('Ubicación:', 'Cargando...', Icons.location_searching, textColor, labelColor);
    }

    if (_userLocation == null || _locationAddress == null) {
      return _buildInfoRow('Ubicación:', 'No disponible', Icons.location_off, textColor, labelColor);
    }

    return _buildInfoRow('Ubicación:', _locationAddress!, Icons.location_on, textColor, labelColor);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.primaryColor,
                width: 3,
              ),
            ),
            child: CircleAvatar(
              radius: 60,
              backgroundColor: Colors.grey[700],
              backgroundImage: ImageUtils.getImage(widget.user.imageUrl),
              onBackgroundImageError: (exception, stackTrace) {
                if(kDebugMode){
                  debugPrint('Error al cargar imagen de perfil: $exception');
                }
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            widget.user.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: textColor,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.user.role,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: labelColor,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 30),
          _buildInfoCard(
            icon: Icons.contact_mail,
            title: 'Información de Contacto',
            children: [
              _buildInfoRow('Correo:', widget.user.email, Icons.email, textColor, labelColor),
              _buildInfoRow('Teléfono:', widget.user.phone, Icons.phone, textColor, labelColor),
              _buildInfoRow('Dirección:', widget.user.address, Icons.home, textColor, labelColor),
              if (widget.user.role.toLowerCase() == 'productor') _buildLocationRow(),
            ],
            cardColor: AppTheme.cardColor,
            textColor: textColor,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon, Color textColor, Color labelColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: labelColor, fontSize: 14),
                ),
                Text(
                  value,
                  style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
    required Color cardColor,
    required Color textColor,
  }) {
    return Card(
      color: cardColor,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor, size: 24),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 24, thickness: 1),
            ...children,
          ],
        ),
      ),
    );
  }
}