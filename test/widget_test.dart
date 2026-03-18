import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

// Asegúrate de que el nombre de tu paquete sea el correcto
import 'package:forensia_app/screens/dashboard_screen.dart';

void main() {
  // 1. Inicializamos el entorno de pruebas de Flutter
  TestWidgetsFlutterBinding.ensureInitialized();

  // 2. Interceptamos las llamadas a AdMob para que el test no colapse
  const MethodChannel adMobChannel = MethodChannel('plugins.flutter.io/google_mobile_ads');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      adMobChannel,
          (MethodCall methodCall) async {
        // Simulamos que cualquier petición a AdMob responde con éxito (null)
        return null;
      },
    );
  });

  testWidgets('Prueba de inicio ForensIA Modular', (WidgetTester tester) async {
    // 3. Construimos nuestra app apuntando a la nueva pantalla modular
    await tester.pumpWidget(MaterialApp(home: ForensiaDashboard()));

    // 4. Esperamos a que terminen de cargar las animaciones y el intento de carga del anuncio
    await tester.pumpAndSettle();

    // 5. Verificamos que el botón principal exista con el NUEVO texto de nuestra interfaz
    expect(find.text('INICIAR ESCANEO'), findsOneWidget);

    // 6. Verificamos que el subtítulo también esté renderizado correctamente
    expect(find.text('Soporta imágenes, video, audio y PDF'), findsOneWidget);
  });
}