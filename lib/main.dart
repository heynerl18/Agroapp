import 'package:agroapp/auth/forgot_password_page.dart';
import 'package:agroapp/auth/login_page.dart';
import 'package:agroapp/layouts/client/client_layout.dart';
import 'package:agroapp/layouts/producer/producer_layout.dart';
import 'package:agroapp/layouts/admin/admin_layout.dart';
import 'package:agroapp/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'pages/welcome_page.dart';
import 'auth/register_page.dart';

void main() async{

  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campovia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppTheme.backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppTheme.primaryColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
          iconTheme: IconThemeData(color: Colors.white),
        ),
      ),
      initialRoute: '/welcome',
      routes: {
        '/welcome': (context) => const WelcomePage(),
        '/login': (context) => const LoginPage(),
        '/forgot_password': (context) => const ForgotPasswordPage(),
        '/register': (context) => const RegisterPage(),
        '/client_layout': (context) => const ClientLayout(),
        '/producer_layout': (context) => const ProducerLayout(),
        '/admin_layout': (context) => const AdminLayout()
      },
    );
  }
}