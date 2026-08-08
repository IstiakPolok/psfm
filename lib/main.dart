import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/supabase_client.dart';
import 'services/auth_service.dart';
import 'services/admin_service.dart';
import 'presentation/login_page.dart';
import 'presentation/dashboard_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase (loads credentials and checks if configured)
  await SupabaseConfig.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(
          create: (_) => AuthService(),
        ),
        ChangeNotifierProxyProvider<AuthService, AdminService>(
          create: (context) => AdminService(
            Provider.of<AuthService>(context, listen: false),
          ),
          update: (context, authService, previousAdminService) {
            if (previousAdminService == null) {
              return AdminService(authService);
            }
            return previousAdminService;
          },
        ),
      ],
      child: MaterialApp(
        title: 'PSFM Admin Portal',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Inter',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0072ff),
            primary: const Color(0xFF0072ff),
            secondary: const Color(0xFF00c6ff),
            background: const Color(0xFFF8FAFC),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF0072ff), width: 1.5),
            ),
          ),
        ),
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    // If loaded user profile exists, present the Dashboard; otherwise present login screen.
    if (authService.currentProfile != null) {
      return const DashboardShell();
    } else {
      return const LoginPage();
    }
  }
}
