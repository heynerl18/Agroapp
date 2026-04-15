import 'dart:async';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/pages/producer/analytics_screen.dart';
import 'package:agroapp/pages/producer/home/producer_home_page.dart';
import 'package:agroapp/pages/producer/producer_orders_page.dart';
import 'package:agroapp/pages/producer/products_page.dart';
import 'package:agroapp/pages/producer/subscription_page.dart';
import 'package:agroapp/services/auth/auth_service.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:agroapp/mixins/subscription_mixin.dart';
import 'package:agroapp/services/subscription/subscription_service.dart';
import 'package:agroapp/utils/dialog_logout_utils.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:agroapp/widgets/profile/edit_profile_page.dart';
import 'package:agroapp/widgets/profile/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';

class ProducerLayout extends StatefulWidget {
  const ProducerLayout({super.key});

  @override
  State<ProducerLayout> createState() => _ProducerLayoutState();
}

class _ProducerLayoutState extends State<ProducerLayout>
    with SubscriptionMixin<ProducerLayout> {
  int _selectedIndex = 0;
  AppUser? _loggedUser;

  // Control de alertas múltiples
  bool _isShowingAlert = false;
  bool _hasShownExpiredNotification = false;
  Timer? _debounceTimer;

  static const Color appGreenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;

  final List<String> _pageTitles = [
    'Campovía - Productor',
    'Mi Perfil',
    'Productos',
    'Estadísticas',
    'Pedidos',
    'Suscripción',
  ];

  final Set<int> _subscriptionRequiredPages = {2, 3, 4};

  @override
  void initState() {
    super.initState();
    _loadLoggedUser();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    super.dispose();
  }

  Future<void> _loadLoggedUser() async {
    final user = await LocalStorageService.getLoggedUser();
    if (user != null) {
      setState(() {
        _loggedUser = user;
      });
      await initSubscriptionWithCheck(user.id);
    }
  }

  @override
  void onSubscriptionStatusChanged(bool isActive) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;

      _reloadUserData();
      if (!isActive &&
          _subscriptionRequiredPages.contains(_selectedIndex) &&
          !_isShowingAlert) {
        _showSubscriptionExpiredDialog();
      }

      // Mostrar notificación de cambio de estado (solo una vez por cambio)
      if (isActive && _hasShownExpiredNotification) {
        // Suscripción reactivada
        ScaffoldMessenger.of(context).clearSnackBars();
        _showSubscriptionStatusNotification(isActive);
        _hasShownExpiredNotification = false;
      } else if (!isActive && !_hasShownExpiredNotification) {
        // Suscripción expirada
        _showSubscriptionStatusNotification(isActive);
        _hasShownExpiredNotification = true;
      }
    });
  }

  void _reloadUserData() async {
    final user = await LocalStorageService.getLoggedUser();
    if (user != null && mounted) {
      setState(() {
        _loggedUser = user;
      });
    }
  }

  void _showSubscriptionStatusNotification(bool isActive) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isActive
              ? '🎉 ¡Suscripción activada! Ya puedes acceder a todas las funciones premium.'
              : '⚠️ Tu suscripción ha expirado. Algunas funciones estarán limitadas.',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: isActive ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 4),
        action: !isActive ? SnackBarAction(
          label: 'Renovar',
          textColor: Colors.white,
          onPressed: () {
            _navigateToSubscriptionPage();
          },
        ) : null,
      ),
    );
  }

  void _showSubscriptionExpiredDialog() {
    if (!mounted || _isShowingAlert) return;
    _isShowingAlert = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: backGroundColor,
          title: const Text(
            'Suscripción Expirada',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Tu suscripción ha expirado. Para continuar usando esta funcionalidad, '
                'necesitas renovar tu suscripción.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _isShowingAlert = false;
                setState(() {
                  _selectedIndex = 0;
                });
              },
              child: const Text(
                'Volver al Inicio',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _isShowingAlert = false;
                _navigateToSubscriptionPage();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: appGreenColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Renovar Suscripción'),
            ),
          ],
        );
      },
    ).then((_) {
      _isShowingAlert = false;
    });
  }

  void _navigateToSubscriptionPage() async {
    ScaffoldMessenger.of(context).clearSnackBars();
    final subscriptionResult = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => SubscriptionPage(
          currentUser: _loggedUser!,
          hasActiveSubscription: hasActiveSubscription,
        ),
      ),
    );

    // Cuando se regrese de la página de suscripción con un resultado
    if (subscriptionResult == true && mounted) {
      _hasShownExpiredNotification = false;
      await Future.delayed(const Duration(milliseconds: 1000));
      _reloadUserData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 ¡Tu estado de suscripción ha sido actualizado!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _onItemTapped(int index) {
    if (index == 5) {
      _navigateToSubscriptionPage();
      return;
    }

    if (_subscriptionRequiredPages.contains(index) && !hasActiveSubscription) {
      _showSubscriptionRequiredDialog(index);
      return;
    }

    setState(() {
      _selectedIndex = index;
    });

    if (index == 1) {
      _loadLoggedUser();
    }
  }

  void _showSubscriptionRequiredDialog(int targetIndex) {
    if (_isShowingAlert) return;
    _isShowingAlert = true;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: backGroundColor,
          title: const Text(
            'Suscripción Requerida',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Esta funcionalidad requiere una suscripción activa. '
                '¿Te gustaría activar tu suscripción ahora?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _isShowingAlert = false;
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _isShowingAlert = false;
                _navigateToSubscriptionPage();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: appGreenColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ver Suscripción'),
            ),
          ],
        );
      },
    ).then((_) {
      _isShowingAlert = false;
    });
  }

  Widget _getCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return ProducerHomePage(
          user: _loggedUser!,
          onMetricTap: (index) {
            _onItemTapped(index);
          },
        );
      case 1:
        return ProfilePage(user: _loggedUser!);
      case 2:
        return _buildSubscriptionWrapper(
          const ProductsPage(),
          'Productos',
          'Administra tu catálogo de productos',
        );
      case 3:
        return _buildSubscriptionWrapper(
          const AnalyticsScreen(),
          'Estadísticas',
          'Visualiza el rendimiento de tus ventas',
        );
      case 4:
        return _buildSubscriptionWrapper(
          const ProducerOrdersPage(),
          'Pedidos',
          'Gestiona todos tus pedidos',
        );
      default:
        return ProducerHomePage(
          user: _loggedUser!,
          onMetricTap: (index) {
            _onItemTapped(index);
          },
        );
    }
  }

  Widget _buildSubscriptionWrapper(Widget child, String featureName, String description) {
    if (hasActiveSubscription) {
      return child;
    }
    return _buildSubscriptionBlockedPage(featureName, description);
  }

  Widget _buildSubscriptionBlockedPage(String featureName, String description) {
    return Scaffold(
      backgroundColor: backGroundColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: appGreenColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: appGreenColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 64,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '$featureName Premium',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Necesitas una suscripción activa para acceder a esta funcionalidad.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white60,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    _navigateToSubscriptionPage();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appGreenColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Ver Planes de Suscripción',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () async {
                  if (_loggedUser != null) {
                    final isActive = await SubscriptionService.checkSubscriptionStatus(_loggedUser!.id);
                    if (isActive && mounted) {
                      setState(() {});
                      _hasShownExpiredNotification = false;
                    }
                  }
                },
                icon: const Icon(Icons.refresh, color: Colors.white70),
                label: const Text(
                  'Verificar Suscripción',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedIndex = 0;
                  });
                },
                child: const Text(
                  'Volver al Inicio',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, int index) {
    final bool isLocked = _subscriptionRequiredPages.contains(index) && !hasActiveSubscription;

    return ListTile(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70),
          if (isLocked) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.lock,
              size: 16,
              color: Colors.orange,
            ),
          ],
        ],
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isLocked ? Colors.white60 : Colors.white,
        ),
      ),
      selected: _selectedIndex == index,
      selectedTileColor: appGreenColor.withOpacity(0.3),
      onTap: () {
        // Llama a la función de navegación adecuada
        if (index == 5) {
          _navigateToSubscriptionPage();
          Navigator.pop(context);
        } else {
          _onItemTapped(index);
          Navigator.pop(context);
        }
      },
      trailing: isLocked
          ? const Text(
        'PREMIUM',
        style: TextStyle(
          fontSize: 10,
          color: Colors.orange,
          fontWeight: FontWeight.bold,
        ),
      )
          : null,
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
          if (hasActiveSubscription)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: const Icon(
                Icons.star,
                color: Colors.orange,
              ),
            ),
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
                    _loggedUser = updatedUser as AppUser;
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
                onTap: (){
                  _onItemTapped(1);
                  Navigator.pop(context);
                },
                child: CircleAvatar(
                  backgroundImage: ImageUtils.getProviderFromFileOrUrl(
                      imageUrl: _loggedUser?.imageUrl
                  ),
                ),
              ),
              decoration: const BoxDecoration(color: appGreenColor),
              otherAccountsPictures: [
                if (hasActiveSubscription)
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.star,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
              ],
            ),
            _buildDrawerItem(Icons.home, 'Inicio', 0),
            _buildDrawerItem(Icons.person, 'Mi Perfil', 1),
            _buildDrawerItem(Icons.shopping_bag, 'Productos', 2),
            _buildDrawerItem(Icons.bar_chart, 'Estadísticas', 3),
            _buildDrawerItem(Icons.local_shipping, 'Mis Pedidos', 4),
            ListTile(
              leading: const Icon(Icons.credit_card, color: Colors.white70),
              title: const Text('Suscripción', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _navigateToSubscriptionPage();
              },
            ),
            const Divider(color: Colors.white10),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Colors.white70),
              title: const Text('Cerrar sesión', style: TextStyle(color: Colors.white)),
              onTap: () async {
                final confirmed = await showCustomConfirmationDialog(
                  context: context,
                  title: 'Confirmar cierre de sesión',
                  content: '¿Estás seguro de que quieres  cerrar sesión?',
                  confirmText: 'Sí, cerrar sesión',
                  cancelText: 'Cancelar',
                );

                if (confirmed) {
                  SubscriptionService.dispose();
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