import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lottie/lottie.dart';
import 'dashboard_screen.dart'; // Asegúrate de que esta ruta apunte a tu ForensiaDashboard

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _onIntroEnd(BuildContext context) async {
    // Guardamos en la memoria del celular que ya vimos el tutorial
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('visto_tutorial', true);

    // Navegamos al Dashboard y borramos el Onboarding del historial
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ForensiaDashboard()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const pageDecoration = PageDecoration(
      titleTextStyle: TextStyle(fontSize: 28.0, fontWeight: FontWeight.bold, color: Colors.cyanAccent),
      bodyTextStyle: TextStyle(fontSize: 16.0, color: Colors.white70),
      bodyPadding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
      pageColor: Color(0xFF121212), // Fondo oscuro forense
      imagePadding: EdgeInsets.zero,
    );

    return IntroductionScreen(
      globalBackgroundColor: const Color(0xFF121212),
      pages: [
        PageViewModel(
          title: "Bienvenido a ForensIA",
          body: "El primer laboratorio de peritaje digital en tu bolsillo. Detecta manipulaciones algorítmicas y deepfakes con precisión nanométrica.",
          image: _buildImage(Icons.fingerprint, Colors.cyan),
          decoration: pageDecoration,
        ),
        PageViewModel(
          title: "Análisis Multimodal",
          body: "Audios clonados, documentos sintéticos, videos manipulados o imágenes generadas por IA. ForensIA procesa cualquier tipo de evidencia.",
          image: _buildImage(Icons.memory, Colors.purpleAccent),
          decoration: pageDecoration,
        ),
        PageViewModel(
          title: "Cadena de Custodia OSINT",
          body: "Extrae evidencias directamente desde redes sociales mediante enlaces, manteniendo la integridad del archivo original con encriptación SHA-256.",
          image: _buildImage(Icons.security, Colors.greenAccent),
          decoration: pageDecoration,
        ),
      ],
      onDone: () => _onIntroEnd(context),
      onSkip: () => _onIntroEnd(context), // Permite saltar el tutorial
      showSkipButton: true,
      skip: const Text('Saltar', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
      next: const Icon(Icons.arrow_forward, color: Colors.cyanAccent),
      done: const Text('Comenzar', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.cyanAccent)),
      dotsDecorator: DotsDecorator(
        size: const Size.square(10.0),
        activeSize: const Size(20.0, 10.0),
        activeColor: Colors.cyanAccent,
        color: Colors.white24,
        spacing: const EdgeInsets.symmetric(horizontal: 3.0),
        activeShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25.0),
        ),
      ),
    );
  }

  Widget _buildImage(IconData icon, Color color) {
    return Center(
      child: Icon(icon, size: 150, color: color),
    );
  }
}