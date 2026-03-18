import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'screens/dashboard_screen.dart'; // Asegúrate de que esta ruta coincida con tu carpeta

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();

  runApp(MaterialApp(
    title: 'ForensIA',
    home: ForensiaDashboard(), // <--- LISTO: Sin la palabra 'const'
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.cyan,
        brightness: Brightness.dark,
        surface: const Color(0xFF1E1E24),
      ),
      fontFamily: 'Roboto',
    ),
    debugShowCheckedModeBanner: false,
  ));
}