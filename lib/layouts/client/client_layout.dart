import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/pages/client/categories_page.dart';
import 'package:agroapp/pages/client/producers_page.dart';
import 'package:agroapp/pages/client/home/client_home_page.dart';
import 'package:agroapp/pages/client/pending_orders_page.dart';
import 'package:agroapp/services/auth/auth_service.dart';
import 'package:agroapp/utils/dialog_logout_utils.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/widgets/profile/edit_profile_page.dart';
import 'package:agroapp/widgets/profile/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:flutter/foundation.dart';

class ClientLayout extends StatefulWidget {
  const ClientLayout({super.key});

  @override
  State<ClientLayout> createState() => _ClientLayoutState();
}

class _ClientLayoutState extends State<ClientLayout> {
  int _selectedIndex = 0;
  AppUser? _loggedUser;

  static const Color appGreenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;

  @override
  void initState() {
    super.initState();
    _loadLoggedUser();
  }

  Future<void> _loadLoggedUser() async {
    final user = await LocalStorageService.getLoggedUser();
    setState(() {
      _loggedUser = user;
    });
  }

  Widget _getCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return ClientHomePage(
          user: _loggedUser!,
          onMetricTap: (index) {
            _onItemTapped(index);
          },
        );
      case 1:
        return ProfilePage(user: _loggedUser!);
      case 2:
        return const CategoriesPage();
      case 3:
        return const ProducersPage();
      case 4:
        return const PendingOrdersPage();
      default:
        return ClientHomePage(
          user: _loggedUser!,
          onMetricTap: (index) {
            _onItemTapped(index);
          },
        );
    }
  }

  final List<String> _pageTitles = const <String>[
    'Campovía - Inicio',
    'Mi Perfil',
    'Categorías',
    'Todos los Productores',
    'Pedidos Pendientes'
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (_selectedIndex == 1) {
      _loadLoggedUser();
    }
  }

  Widget _buildDrawerItem(IconData icon, String title, int index) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      selected: _selectedIndex == index,
      selectedTileColor: appGreenColor.withOpacity(0.3),
      onTap: () {
        _onItemTapped(index);
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loggedUser == null) {
      return const Scaffold(
        backgroundColor: backGroundColor,
        body: Center(
          child: CircularProgressIndicator(color: Colors.green),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backGroundColor,
      appBar: AppBar(
        title: Text(_pageTitles[_selectedIndex], style: const TextStyle(color: Colors.white)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: appGreenColor,
        elevation: 0,
        actions: [
          if (_selectedIndex == 1)
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () async {
                final updatedUser = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProfilePage(user: _loggedUser!),
                  ),
                );
                if (updatedUser != null) {
                  setState(() {
                    _loggedUser = updatedUser;
                  });
                }
              },
            ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: backGroundColor,
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            UserAccountsDrawerHeader(
              accountName: Text(_loggedUser!.name, style: const TextStyle(color: Colors.white)),
              accountEmail: Text(_loggedUser!.email, style: const TextStyle(color: Colors.white70)),
              currentAccountPicture: GestureDetector(
                onTap: () {
                  _onItemTapped(1);
                  Navigator.pop(context);
                },
                child: CircleAvatar(
                  backgroundImage: ImageUtils.getProviderFromFileOrUrl(
                      imageUrl: _loggedUser!.imageUrl
                  ),
                  onBackgroundImageError: (exception, stackTrace) {
                    if(kDebugMode){
                      debugPrint('Error al cargar imagen: $exception');
                    }
                  },
                ),
              ),
              decoration: const BoxDecoration(
                color: appGreenColor,
              ),
            ),
            _buildDrawerItem(Icons.home, 'Inicio', 0),
            _buildDrawerItem(Icons.person, 'Mi Perfil', 1),
            _buildDrawerItem(Icons.category, 'Categorías', 2),
            //_buildDrawerItem(Icons.people, 'Productores', 3),
            _buildDrawerItem(Icons.shopping_cart, 'Pedidos', 4),
            const Divider(color: Colors.white10),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Colors.white70),
              title: const Text('Cerrar sesión', style: TextStyle(color: Colors.white)),
              onTap: () async {
                final confirmed = await showCustomConfirmationDialog(
                  context: context,
                  title: 'Confirmar cierre de sesión',
                  content: '¿Estás seguro de que quieres cerrar sesión?',
                  confirmText: 'Sí, cerrar sesión',
                  cancelText: 'Cancelar',
                );

                if(confirmed){
                  await AuthService.signOutAll();
                  if (!context.mounted) return;
                  Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
                }
              },
            ),
          ],
        ),
      ),
      body: _getCurrentPage(),
    );
  }
}
