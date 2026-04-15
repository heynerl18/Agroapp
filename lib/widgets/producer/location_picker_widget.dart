import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:agroapp/theme/app_theme.dart';

class LocationPickerWidget extends StatefulWidget {

  final Function(double? latitude, double? longitude) onLocationChanged;
  final double? initialLatitude;
  final double? initialLongitude;
  final bool isRequired;
  final String title;

  const LocationPickerWidget({
    super.key,
    required this.onLocationChanged,
    this.initialLatitude,
    this.initialLongitude,
    this.isRequired = false,
    this.title = 'Ubicación del negocio',
  });

  @override
  State<LocationPickerWidget> createState() => _LocationPickerWidgetState();
}

class _LocationPickerWidgetState extends State<LocationPickerWidget> {
  static const Color greenColor = AppTheme.primaryColor;

  double? _latitude;
  double? _longitude;
  bool _isLoadingLocation = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _latitude = widget.initialLatitude;
    _longitude = widget.initialLongitude;
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Los servicios de ubicación están desactivados. Por favor, actívalos en la configuración.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Permisos de ubicación denegados. Necesitamos acceso a tu ubicación.';
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw 'Los permisos de ubicación están denegados permanentemente. Por favor, actívalos desde la configuración de la app.';
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 15),
      );

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationError = null;
      });

      widget.onLocationChanged(_latitude, _longitude);

      _showSuccessMessage();
    } catch (e) {
      setState(() => _locationError = e.toString());
      _showErrorMessage(e.toString());
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  void _clearLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _locationError = null;
    });
    widget.onLocationChanged(null, null);
  }

  void _showSuccessMessage() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ubicación obtenida correctamente', style: TextStyle(color: Colors.white)),
          backgroundColor: greenColor,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _showErrorMessage(String error) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $error', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  bool get hasLocation => _latitude != null && _longitude != null;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              widget.title,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            if (widget.isRequired) ...[
              const SizedBox(width: 4),
              const Text('*', style: TextStyle(color: Colors.redAccent)),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.textFieldFillColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _locationError != null
                  ? Colors.redAccent
                  : Colors.grey[700]!,
            ),
          ),
          child: Column(
            children: [
              // Estado de la ubicación
              if (hasLocation) ...[
                const Icon(Icons.location_on, color: greenColor, size: 32),
                const SizedBox(height: 8),
                const Text(
                  '✓ Ubicación guardada',
                  style: TextStyle(color: greenColor, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  'Lat: ${_latitude!.toStringAsFixed(6)}\nLng: ${_longitude!.toStringAsFixed(6)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ] else ...[
                const Icon(Icons.location_off, color: Colors.white70, size: 32),
                const SizedBox(height: 8),
                Text(
                  widget.isRequired
                      ? 'Ubicación requerida'
                      : 'Sin ubicación',
                  style: TextStyle(
                    color: widget.isRequired ? Colors.orange : Colors.white70,
                    fontWeight: widget.isRequired ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Botones de acción
              Row(
                children: [
                  Expanded(
                    flex: hasLocation ? 2 : 3,
                    child: ElevatedButton.icon(
                      onPressed: _isLoadingLocation ? null : _getCurrentLocation,
                      icon: _isLoadingLocation
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.my_location, color: Colors.white, size: 18),
                      label: Text(
                        _isLoadingLocation
                            ? 'Obteniendo...'
                            : (hasLocation ? 'Actualizar' : 'Obtener ubicación'),
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: greenColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),

                  if (hasLocation) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: OutlinedButton.icon(
                        onPressed: _clearLocation,
                        icon: const Icon(Icons.clear, color: Colors.white70, size: 16),
                        label: const Text(
                          'Limpiar',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white70),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // Mensaje de error
              if (_locationError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _locationError!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}