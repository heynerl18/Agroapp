import 'package:flutter/material.dart';
import 'package:agroapp/widgets/producer/location_picker_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:io';

class CompleteProfileSheet extends StatefulWidget {
  final String uid;
  final String name;
  final String email;
  final String imageUrl;

  const CompleteProfileSheet({
    super.key,
    required this.uid,
    required this.name,
    required this.email,
    required this.imageUrl,
  });

  static Future<AppUser?> open(
      BuildContext context, {
        required String uid,
        required String name,
        required String email,
        required String imageUrl,
      }) {
    return showModalBottomSheet<AppUser?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: CompleteProfileSheet(
          uid: uid, name: name, email: email, imageUrl: imageUrl,
        ),
      ),
    );
  }

  @override
  State<CompleteProfileSheet> createState() => _CompleteProfileSheetState();
}

class _CompleteProfileSheetState extends State<CompleteProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String? _selectedRole;
  bool _saving = false;
  double? _latitude;
  double? _longitude;

  String? _errorMessage;
  Timer? _errorTimer;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _errorTimer?.cancel();
    super.dispose();
  }

  ImageProvider<Object> _getUserImageProvider() {
    if (widget.imageUrl.isNotEmpty) {
      if (widget.imageUrl.startsWith('assets/')) {
        return AssetImage(widget.imageUrl);
      } else if (widget.imageUrl.startsWith('http')) {
        return NetworkImage(widget.imageUrl);
      } else {
        return FileImage(File(widget.imageUrl));
      }
    } else {
      return const AssetImage('assets/profiles/profile-image.jpg');
    }
  }

  void _onLocationChanged(double? latitude, double? longitude){
    setState(() {
      _latitude  = latitude;
      _longitude = longitude;
    });
  }

  void _showErrorMessage(String msg) {
    _errorTimer?.cancel();

    setState(() {
      _errorMessage = msg;
    });

    _errorTimer = Timer(const Duration(seconds: 3), () {
      if(mounted) {
        setState(() {
          _errorMessage = null;
        });
      }
    });
  }

  InputDecoration _deco(String label, {IconData? icon}) => InputDecoration(
    prefixIcon: icon != null ? Icon(icon, color: Colors.white70) : null,
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    filled: true,
    fillColor: AppTheme.textFieldFillColor,
    errorStyle: const TextStyle(color: Colors.redAccent),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.grey[700]!),
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: AppTheme.primaryColor),
    ),
    errorBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: Colors.redAccent),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: Colors.redAccent),
    ),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedRole == null) {
      _showErrorMessage('Selecciona un rol.');
      return;
    }

    if(_selectedRole == 'Productor' && (_latitude == null || _longitude == null)){
      _showErrorMessage('Los productores deben proporcionar su ubicación.');
      return;
    }

    setState(() => _saving = true);
    try {
      final user = AppUser(
        id: widget.uid,
        name: widget.name.isNotEmpty ? widget.name : widget.email.split('@').first,
        email: widget.email,
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        imageUrl: widget.imageUrl,
        role: _selectedRole!,
        latitude: _selectedRole == 'Productor' ? _latitude : null,
        longitude: _selectedRole == 'Productor' ? _longitude : null,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .set(user.toMap(), SetOptions(merge: true));

      await LocalStorageService.saveLoggedUser(user);

      if (!mounted) return;
      Navigator.of(context).pop<AppUser?>(user);
    } catch (_) {
      if (mounted) {
        _showErrorMessage('Error al guardar. Intenta de nuevo');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Form(
          key: _formKey,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle del modal
                Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2)
                    )
                ),
                const SizedBox(height: 14),

                // Header con avatar y info del usuario
                Row(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.grey[700],
                    backgroundImage: _getUserImageProvider(),
                    onBackgroundImageError: (exception, stackTrace) {
                      if(kDebugMode){
                        debugPrint('Error al cargar imagen: $exception');
                      }
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                widget.name.isNotEmpty ? widget.name : widget.email.split('@').first,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600
                                ),
                                overflow: TextOverflow.ellipsis
                            ),
                            const SizedBox(height: 2),
                            Text(
                                widget.email,
                                style: const TextStyle(color: Colors.white70),
                                overflow: TextOverflow.ellipsis
                            ),
                          ]
                      )
                  ),
                ]),
                const SizedBox(height: 18),

                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _errorMessage != null ? 1.0 : 0.0,
                    child: _errorMessage != null
                        ? Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12.0),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.redAccent,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),
                ),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Rol',
                    style: TextStyle(color: Colors.grey[300], fontSize: 13)
                  )
                ),
                const SizedBox(height: 8),
                Wrap(
                    spacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('Cliente'),
                        selected: _selectedRole == 'Cliente',
                        onSelected: (v) => setState(() => _selectedRole = v ? 'Cliente' : null),
                        selectedColor: AppTheme.primaryColor.withOpacity(0.25),
                        labelStyle: TextStyle(
                            color: _selectedRole == 'Cliente' ? Colors.white : Colors.white70
                        ),
                        backgroundColor: const Color(0xFF2A2A2A),
                      ),
                      ChoiceChip(
                        label: const Text('Productor'),
                        selected: _selectedRole == 'Productor',
                        onSelected: (v) => setState(() => _selectedRole = v ? 'Productor' : null),
                        selectedColor: AppTheme.primaryColor.withOpacity(0.25),
                        labelStyle: TextStyle(
                            color: _selectedRole == 'Productor' ? Colors.white : Colors.white70
                        ),
                        backgroundColor: const Color(0xFF2A2A2A),
                      ),
                    ]
                ),

                if(_selectedRole == 'Productor') ...[
                  const SizedBox(height: 16),
                  LocationPickerWidget(
                      title: 'Ubicación de tu negocio',
                      isRequired: true,
                      onLocationChanged: _onLocationChanged
                  )
                ],
                const SizedBox(height: 16),

                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: _deco('Teléfono', icon: Icons.phone),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return 'El teléfono es requerido';
                    if (t.length < 6) return 'Teléfono inválido';
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _addressCtrl,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 2,
                  decoration: _deco('Dirección', icon: Icons.location_on),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'La dirección es requerida' : null,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _saving
                        ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white
                        )
                    )
                        : const Text(
                        'Guardar y continuar',
                        style: TextStyle(color: Colors.white, fontSize: 16)
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                
                SizedBox(height: MediaQuery.of(context).viewInsets.bottom > 0 ? 20 : 0),
              ]
          ),
        ),
      ),
    );
  }
}