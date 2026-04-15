import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_links/app_links.dart';
import 'dart:async';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:flutter/foundation.dart';

class SubscriptionPage extends StatefulWidget {
  final AppUser currentUser;
  final bool hasActiveSubscription;
  final String serverUrl = 'https://connect-paypal-api-161981766829.us-central1.run.app/api/paypal/create-subscription';

  const SubscriptionPage({
    super.key,
    required this.currentUser,
    required this.hasActiveSubscription,
  });

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> with WidgetsBindingObserver {
  static const Color greenColor = AppTheme.primaryColor;
  static const Color backGroundColor = AppTheme.backgroundColor;

  bool _isLoading = false;
  bool _isShowingDialog = false;
  bool _isInitialized = false;
  bool _isDisposed = false;

  AppLinks? _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  static final Set<String> _processedPayments = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeDeepLinks();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && !_isDisposed) {
      _checkForInitialLink();
    }
  }

  Future<void> _initializeDeepLinks() async {
    if (_isDisposed) return;

    try {

      _appLinks ??= AppLinks();

      await _linkSubscription?.cancel();
      _linkSubscription = null;

      // Configurar listener para enlaces entrantes
      _linkSubscription = _appLinks!.uriLinkStream.listen(
            (uri) {
          if (!_isDisposed && mounted) {
            _handleDeepLink(uri);
          }
        },
        onError: (err) {
          if(kDebugMode){
            debugPrint('Error en deep link: $err');
          }
        },
      );

      await _checkForInitialLink();

      if (!_isDisposed && mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      if (!_isDisposed && mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    }
  }

  Future<void> _checkForInitialLink() async {
    try {
      final initialUri = await _appLinks?.getInitialLink();
      if (initialUri != null && !_isDisposed && mounted) {
        await Future.delayed(const Duration(milliseconds: 100));
        if (!_isDisposed && mounted) {
          _handleDeepLink(initialUri);
        }
      }
    } catch (e) {
      if(kDebugMode){
        debugPrint('Error verificando enlace inicial: $e');
      }
    }
  }

  void _handleDeepLink(Uri uri) {
    if (_isDisposed || !mounted) {
      return;
    }

    // Verificar que sea nuestro esquema
    if (uri.scheme != 'myapp' || uri.host != 'payment') {
      if(kDebugMode){
        debugPrint('Esquema no reconocido: ${uri.scheme}://${uri.host}');
      }
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed || !mounted) return;

      if (uri.pathSegments.contains('success')) {
        final subscriptionId = uri.queryParameters['subscription_id'] ?? 'unknown';
        if (_processedPayments.contains(subscriptionId)) {
          _navigateBackWithResult(true);
          return;
        }

        _processedPayments.add(subscriptionId);
        _showPaymentSuccessDialog(subscriptionId);

      } else if (uri.pathSegments.contains('cancel')) {
        _handlePaymentCancellation();
      }
    });
  }

  void _showPaymentSuccessDialog(String subscriptionId) {
    if (_isDisposed || !mounted || _isShowingDialog) {
      return;
    }

    if (_isLoading) {
      setState(() {
        _isLoading = false;
      });
    }

    _isShowingDialog = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('¡Pago Exitoso!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🎉 ¡Bienvenido a Premium!'),
            const SizedBox(height: 8),
            const Text('Tu suscripción ha sido activada exitosamente.'),
            const SizedBox(height: 8),
            Text(
              'ID: $subscriptionId',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (mounted) {
                Navigator.of(context).pop();
                _navigateBackWithResult(true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: greenColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('✨ Continuar'),
          ),
        ],
      ),
    ).then((_) {
      if (!_isDisposed) {
        _isShowingDialog = false;
      }
    });
  }

  void _handlePaymentCancellation() {
    if (_isDisposed || !mounted) return;

    if (_isLoading) {
      setState(() {
        _isLoading = false;
      });
    }

    if (!_isShowingDialog) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pago cancelado por el usuario.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
    }
   }

  void _navigateBackWithResult(bool success) {
    if (!_isDisposed && mounted && Navigator.canPop(context)) {
      Navigator.of(context).pop(success);
    }
  }

  Future<void> _createSubscription() async {
    if (_isLoading || _isDisposed) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {

      final response = await http.post(
        Uri.parse(widget.serverUrl),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'plan_type': 'monthly',
          'user_id': widget.currentUser.id,
          'user_email': widget.currentUser.email,
        }),
      );

      if (_isDisposed || !mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final links = data['links'] as List;

        final approvalLink = links
            .firstWhere(
              (link) => link['rel'] == 'approve',
          orElse: () => null,
        )?['href'] as String?;

        if (approvalLink != null) {

          final launched = await launchUrl(
            Uri.parse(approvalLink),
            mode: LaunchMode.externalApplication,
          );

          if (!launched && mounted && !_isDisposed) {
            _showError('No se pudo abrir el navegador');
          }
        } else {
          if (mounted && !_isDisposed) {
            _showError('No se encontró el enlace de aprobación');
          }
        }
      } else {
        if (mounted && !_isDisposed) {
          _showError('Error del servidor: ${response.statusCode}');
        }
      }
    } catch (e) {
      if (mounted && !_isDisposed) {
        _showError('Error: $e');
      }
    }

    if (mounted && !_isDisposed) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showError(String message) {
    if (_isDisposed || !mounted) return;

    setState(() {
      _isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: greenColor,
      ),
    );
  }

  @override
  void dispose() {

    _isDisposed = true;

    WidgetsBinding.instance.removeObserver(this);

    _linkSubscription?.cancel();
    _linkSubscription = null;

    _appLinks = null;

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    if (_isDisposed) {
      return const Scaffold(
        body: Center(child: Text('Cerrando...')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suscripción Premium'),
        backgroundColor: greenColor,
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: const Color(0xFF0D1117),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {

    if (_isDisposed) {
      return const Center(child: Text('Cerrando...'));
    }

    if (!_isInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Inicializando...',
              style: TextStyle(fontSize: 16, color: Colors.white),
            ),
          ],
        ),
      );
    }

    if (widget.currentUser.id.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            SizedBox(height: 16),
            Text(
              'Error: Datos de usuario no válidos',
              style: TextStyle(fontSize: 16, color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return widget.hasActiveSubscription
        ? _buildActiveSubscriptionView()
        : _buildSubscriptionOptions();
  }

  Widget _buildActiveSubscriptionView() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.star,
              size: 80,
              color: Colors.orange,
            ),
            SizedBox(height: 24),
            Text(
              '¡Eres usuario Premium!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            Text(
              'Tu suscripción está activa y puedes acceder a todas las funcionalidades premium.',
              style: TextStyle(fontSize: 16, color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriptionOptions() {
    return Center(
        child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.credit_card,
                  size: 80,
                  color: Colors.amber,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Suscripción Premium',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Accede a todas las funcionalidades premium de la aplicación.',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  child: ElevatedButton(
                    onPressed: (_isLoading || _isDisposed) ? null : _createSubscription,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20,vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Procesando...',
                          style: TextStyle(fontSize: 16),
                        ),
                      ],
                    )
                        : const Text(
                      '⭐ Suscribirse',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                if (_isLoading) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Se abrirá PayPal en el navegador. Completa el pago y regresa a la app.',
                    style: TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
        ),
    );
  }
}