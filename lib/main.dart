import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/product_list_page.dart';
import 'pages/add_product_page.dart';
import 'pages/category_management_page.dart';
import 'widgets/admin_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'E-Ticaret Admin Panel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
        ),
      ),
      home: const AuthWrapper(),
      routes: {
        '/dashboard': (context) => const AdminLayout(
              currentPage: '/dashboard',
              child: DashboardPage(),
            ),
        '/products': (context) => const AdminLayout(
              currentPage: '/products',
              child: ProductListPage(),
            ),
        '/add-product': (context) => const AdminLayout(
              currentPage: '/add-product',
              child: AddProductPage(),
            ),
        '/categories': (context) => const AdminLayout(
              currentPage: '/categories',
              child: CategoryManagementPage(),
            ),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Yükleniyor durumu
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Kullanıcı giriş yapmışsa admin paneli göster
        if (snapshot.hasData && snapshot.data != null) {
          return const AdminLayout(
            currentPage: '/dashboard',
            child: DashboardPage(),
          );
        }

        // Kullanıcı giriş yapmamışsa login sayfasını göster
        return const LoginPage();
      },
    );
  }
}
