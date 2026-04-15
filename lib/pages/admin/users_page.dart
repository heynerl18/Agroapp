import 'dart:io';
import 'package:flutter/material.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/widgets/admin/user_modal.dart';
import 'package:agroapp/theme/app_theme.dart';

const Color appGreenColor = AppTheme.primaryColor;

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final TextEditingController _searchController = TextEditingController();
  List<AppUser> _allUsers = [];
  List<AppUser> _filteredUsers = [];
  bool _loading = true;
  String? _deletingUserId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterUsers);
    _loadUsersFromFirebase();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsersFromFirebase() async {
    setState(() => _loading = true);
    try {
      final users = await FirebaseStorageService.fetchUsers();
      setState(() {
        _allUsers = users;
        _filteredUsers = users;
      });
    } catch (e) {
      _showMessage('Error al cargar usuarios: $e', isError: true);
    } finally {
      setState(() => _loading = false);
    }
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers = _allUsers.where((user) {
        final name = user.name.toLowerCase();
        return name.contains(query);
      }).toList();
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(color: Colors.white)),
          backgroundColor: isError ? Colors.redAccent : appGreenColor,
          duration: Duration(seconds: isError ? 3 : 2),
        )
      );
    }
  }

  Future<void> _deleteUserFromFirebase(String userId) async {
    setState(() => _deletingUserId = userId);
    try {
      final user = _allUsers.firstWhere((u) => u.id == userId);
      final imageUrl = user.imageUrl;

      await FirebaseStorageService.deleteUser(userId);

      if (imageUrl.startsWith('http') && imageUrl.contains('cloudinary.com')) {
        final publicId = CloudinaryService.extractPublicId(imageUrl);
        if (publicId != null) {
          await CloudinaryService.deleteImage(publicId);
        }
      }

      await _loadUsersFromFirebase();
      _showMessage('Usuario eliminado con éxito!');
    } catch (e) {
      _showMessage('Error al eliminar usuario: $e', isError: true);
    } finally {
      setState(() => _deletingUserId = null);
    }
  }

  Future<void> _showUserModal({AppUser? user}) async {
    final bool isEditing = user != null;
    final result = await showModalBottomSheet<AppUser>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => UserModal(user: user),
    );
    if (result != null) {
      _loadUsersFromFirebase();
      _showMessage(isEditing ? 'Usuario actualizado con éxito!' : 'Usuario agregado con éxito!');
    }
  }

  void _showDeleteConfirmationDialog(AppUser user) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[850],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          title: const Text('Confirmar Eliminación', style: TextStyle(color: Colors.white)),
          content: Text(
            '¿Estás seguro de que quieres eliminar al usuario "${user.name}"? Esta acción no se puede deshacer.',
            style: const TextStyle(color: Colors.white70),
          ),
          actionsPadding: const EdgeInsets.only(bottom: 20, left: 10, right: 10),
          actions: <Widget>[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _deleteUserFromFirebase(user.id);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16.0, left: 8.0, right: 8.0, bottom: 4.0),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Buscar usuario o rol',
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () => _searchController.clear(),
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.grey[800],
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: appGreenColor, width: 2),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(appGreenColor),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Cargando usuarios...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              )
                  : _filteredUsers.isEmpty && _searchController.text.isEmpty
                  ? const Center(
                child: Text(
                  'No hay usuarios. ¡Añade algunos!',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              )
                  : _filteredUsers.isEmpty
                  ? const Center(
                child: Text(
                  'No se encontraron usuarios para tu búsqueda.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: _filteredUsers.length,
                itemBuilder: (context, index) {
                  final user = _filteredUsers[index];
                  final bool isDeletingThisUser = _deletingUserId == user.id;
                  ImageProvider<Object> userImage;

                  if (user.imageUrl.isNotEmpty) {
                    if (user.imageUrl.startsWith('assets/')) {
                      userImage = AssetImage(user.imageUrl);
                    } else if (user.imageUrl.startsWith('http')) {
                      userImage = NetworkImage(user.imageUrl);
                    } else {
                      userImage = FileImage(File(user.imageUrl));
                    }
                  } else {
                    userImage = const AssetImage('assets/profiles/profile-image.jpg');
                  }

                  return Stack(
                    children: [
                      Card(
                        color: Colors.grey[850],
                        margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12.0),
                          leading: CircleAvatar(
                            radius: 28,
                            backgroundColor: Colors.grey[700],
                            backgroundImage: userImage,
                            onBackgroundImageError: (exception, stackTrace) {
                              debugPrint('Error al cargar imagen: $exception');
                            },
                          ),
                          title: Text(
                            user.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                user.email,
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                              if (user.phone.isNotEmpty)
                                Text(
                                  'Tel: ${user.phone}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                                ),
                              Row(
                                children: [
                                  Text(
                                    'Rol: ${user.role ?? 'N/A'}',
                                    style: TextStyle(
                                      color: user.role == 'Administrador'
                                          ? Colors.orange
                                          : user.role == 'Productor'
                                          ? Colors.blue
                                          : Colors.lightGreen,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),

                                  if (user.isProducer) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: user.hasActiveSubscription ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: user.hasActiveSubscription ? Colors.green : Colors.red,
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        user.hasActiveSubscription ? 'Sub: ACTIVO' : 'Sub: INACTIVO',
                                        style: TextStyle(
                                          color: user.hasActiveSubscription ? Colors.green : Colors.red,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: Colors.white),
                            color: Colors.grey[800],
                            onSelected: (value) async {
                              if (value == 'edit') {
                                _showUserModal(user: user);
                              } else if (value == 'delete') {
                                _showDeleteConfirmationDialog(user);
                              }
                            },
                            itemBuilder: (BuildContext context) => [
                              const PopupMenuItem<String>(
                                value: 'edit',
                                child: Text('Editar', style: TextStyle(color: Colors.white)),
                              ),
                              const PopupMenuItem<String>(
                                value: 'delete',
                                child: Text('Borrar', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                          onTap: () => _showUserModal(user: user),
                        ),
                      ),
                      if (isDeletingThisUser)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(color: appGreenColor),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        Positioned(
          bottom: 16.0,
          right: 16.0,
          child: FloatingActionButton.extended(
            onPressed: () => _showUserModal(),
            backgroundColor: appGreenColor,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Agregar', style: TextStyle(color: Colors.white)),
          ),
        ),
      ],
    );
  }

}