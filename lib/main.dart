import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/Screens/user/Splash_Screen.dart';
import 'package:cybershield_ai/screens/image_check_screen.dart';
import 'package:cybershield_ai/shared/app_providers.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: buildAppProviders(),
      child: MaterialApp(
        title: 'CyberShield AI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routes: {
          '/image-check': (_) => const ImageCheckScreen(),
        },
        // Start with the visual splash; it will wait then route based on auth
        home: const SplashScreen(),
        // Quick test option:
        // home: const ImageCheckScreen(),
      ),
    );
  }
}
