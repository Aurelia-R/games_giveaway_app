import 'package:flutter/material.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'controllers/game_controller.dart';
import 'controllers/auth_controller.dart';
import 'services/auth_service.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/feedback_screen.dart';
 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  // Start Supabase
  await Supabase.initialize(
    url: 'https://vuylwajaasemwflwubbi.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZ1eWx3YWphYXNlbXdmbHd1YmJpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE3NDUyMjcsImV4cCI6MjA3NzMyMTIyN30.Bt-f7BKC6OzQ6H-wg-RPUxikuHCQzvbq_aDP2Qa3-cI',
  );

  // Start auth
  AuthService().initialize();

  

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => GameController()),
        
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: const CheckAuth(),
        routes: {
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/settings': (_) => const SettingsScreen(),
          '/detail': (_) => const DetailScreen(),
          '/feedback': (_) => const FeedbackScreen(),
          
        },
      ),
    );
  }
}

class CheckAuth extends StatefulWidget {
  const CheckAuth({super.key});

  @override
  State<CheckAuth> createState() => _CheckAuthState();
}

class _CheckAuthState extends State<CheckAuth> {
  @override
  void initState() {
    super.initState();
    // Check if user is logged in
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthController>().initialize().then((_) {
        if (mounted) {
          final auth = context.read<AuthController>();
          // Set user id for games
          context.read<GameController>().setCurrentUserId(auth.currentUser?.id);
          setState(() {});
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    if (authController.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (authController.isAuthenticated) {
      // Make sure user id is set
      context.read<GameController>().setCurrentUserId(
        authController.currentUser!.id,
      );
      return const HomeScreen();
    } else {
      context.read<GameController>().setCurrentUserId(null);
      return const LoginScreen();
    }
  }
}
