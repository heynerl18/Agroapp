import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/pages/admin/admin_home_page.dart';
import 'package:agroapp/pages/admin/categories_page.dart';
import 'package:agroapp/pages/admin/users_page.dart';
import 'package:agroapp/services/auth/auth_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/utils/dialog_logout_utils.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:agroapp/widgets/profile/edit_profile_page.dart';
import 'package:agroapp/widgets/profile/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';

class AdminLayout extends StatefulWidget {
  const AdminLayout({super.key});

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  int _selectedIndex = 0;
  AppUser? _loggedUser;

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
    switch(_selectedIndex){
      case 0:
        return AdminHomePage(
          onManageCategories: () => _onItemTapped(2),
          onManageUsers: () => _onItemTapped(3),
          user: _loggedUser
        );
      case 1:
        return ProfilePage(user: _loggedUser!);
      case 2:
        return const CategoriesPage();
      case 3:
        return const UsersPage();
      default:
        return AdminHomePage(
          onManageCategories: () => _onItemTapped(2),
          onManageUsers: () => _onItemTapped(3),
            user: _loggedUser
        );
    }
  }

  final List<String> _pageTitles = const <String>[
    'Campovía - Admin',
     'Perfil',
    'Categorías',
    'Usuarios',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildDrawerItem(IconData icon, String title, int index) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      selected: _selectedIndex == index,
      selectedTileColor: AppTheme.primaryColor.withOpacity(0.3),
      onTap: () {
        _onItemTapped(index);
        Navigator.pop(context);
      }
    );
  }

  @override
  Widget build(BuildContext context) {

    if (_loggedUser == null) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF8DA43D)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_pageTitles[_selectedIndex], style: const TextStyle(color: Colors.white)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        actions: [
          if(_selectedIndex == 1)
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () async {
                final updateUser = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => EditProfilePage(user: _loggedUser!),
                  )
                );
                if(updateUser != null){
                  setState(() {
                    _loggedUser = updateUser;
                  });
                }
              },
            )
        ],
      ),
      drawer: Drawer(
        backgroundColor: AppTheme.backgroundColor,
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            UserAccountsDrawerHeader(
              accountName: Text(_loggedUser!.name, style: const TextStyle(color: Colors.white)),
              accountEmail: Text(_loggedUser!.email, style: const TextStyle(color: Colors.white70)),
              currentAccountPicture: GestureDetector(
                onTap: (){
                  _onItemTapped(1);
                  Navigator.pop(context);
                },
                child: CircleAvatar(
                  backgroundImage: ImageUtils.getProviderFromFileOrUrl(
                    imageUrl: _loggedUser?.imageUrl
                  )
                ),
              ),
              decoration: const BoxDecoration(
                color: AppTheme.primaryColor,
              ),
            ),
            _buildDrawerItem(Icons.home, 'Inicio', 0),
            _buildDrawerItem(Icons.person, 'Mi perfil', 1),
            _buildDrawerItem(Icons.category, 'Categorías', 2),
            _buildDrawerItem(Icons.people, 'Usuarios', 3),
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
                  if(!context.mounted) return;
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