import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'screens/dashboard_screen.dart'; // Ajusta la ruta a tu Dashboard
import 'screens/onboarding_screen.dart'; // Importa la nueva pantalla

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();

  // Verificamos si es la primera vez que abre la app
  final prefs = await SharedPreferences.getInstance();
  final bool vistoTutorial = prefs.getBool('visto_tutorial') ?? false;

  runApp(ForensiaApp(vistoTutorial: vistoTutorial));
}

class ForensiaApp extends StatelessWidget {
  final bool vistoTutorial;

  const ForensiaApp({super.key, required this.vistoTutorial});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ForensIA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.cyan,
        scaffoldBackgroundColor: const Color(0xFF121212), // Fondo oscuro
      ),
      // Si ya vio el tutorial, va al Dashboard; si no, al Onboarding
      home: vistoTutorial ? const ForensiaDashboard() : const OnboardingScreen(),
    );
  }
}