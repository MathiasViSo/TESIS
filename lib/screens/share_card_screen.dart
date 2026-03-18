import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:ui';

class ShareCardScreen extends StatefulWidget {
  final Map<String, dynamic> datosForense;
  final String pathArchivo;

  const ShareCardScreen({Key? key, required this.datosForense, required this.pathArchivo}) : super(key: key);

  @override
  _ShareCardScreenState createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  // Controlador para capturar el widget como imagen
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _estaCompartiendo = false;

  Future<void> _compartirTarjeta() async {
    setState(() => _estaCompartiendo = true);
    try {
      // 1. Tomamos la "foto" del widget
      final imageBytes = await _screenshotController.capture(delay: const Duration(milliseconds: 10));
      if (imageBytes != null) {
        // 2. Guardamos la imagen en la memoria caché del teléfono
        final directory = await getTemporaryDirectory();
        final imagePath = await File('${directory.path}/veredicto_forensia.png').create();
        await imagePath.writeAsBytes(imageBytes);

        // 3. Abrimos el menú nativo de compartir (WhatsApp, Instagram, etc.)
        await Share.shareXFiles([XFile(imagePath.path)], text: 'Verificación Forense realizada con ForensIA 🔍');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al compartir: $e')));
    } finally {
      setState(() => _estaCompartiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final analisis = widget.datosForense['analisis'];
    final esRiesgoAlto = analisis['nivel_riesgo'] == 'ALTO';
    // CORRECCIÓN AQUÍ: Cambiamos esAmbigüo por esAmbiguo (sin diéresis)
    final esAmbiguo = analisis['nivel_riesgo'] == 'AMBIGUO';
    final tipoEvidencia = widget.datosForense['tipo_evidencia'] ?? 'DESCONOCIDO';
    final esImagen = ['jpg', 'jpeg', 'png', 'webp'].contains(widget.pathArchivo.split('.').last.toLowerCase());

    Color colorSello = Colors.greenAccent;
    String textoSello = "100% REAL";
    IconData iconoSello = Icons.verified_user_rounded;

    if (esRiesgoAlto) {
      colorSello = Colors.redAccent;
      textoSello = "ALTERADO / IA";
      iconoSello = Icons.warning_amber_rounded;
    } else if (esAmbiguo) { // CORRECCIÓN AQUÍ TAMBIÉN
      colorSello = Colors.orangeAccent;
      textoSello = "NO CONCLUYENTE";
      iconoSello = Icons.help_outline_rounded;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Generar Sello Social"),
        backgroundColor: Colors.black87,
      ),
      backgroundColor: Colors.black,
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Padding(
                padding: EdgeInsets.all(20.0),
                child: Text("Previsualización de la Tarjeta", style: TextStyle(color: Colors.grey, fontSize: 16)),
              ),

              // --- EL WIDGET QUE SERÁ CAPTURADO ---
              Screenshot(
                controller: _screenshotController,
                child: Container(
                  width: 350,
                  height: 350, // Formato cuadrado (1:1) ideal para Instagram/WhatsApp
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(0),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Fondo: Imagen desenfocada o Color sólido
                      if (esImagen)
                        Image.file(File(widget.pathArchivo), fit: BoxFit.cover)
                      else
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [Colors.blueGrey.shade900, Colors.black], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          ),
                          child: Icon(tipoEvidencia == "VIDEO" ? Icons.movie : Icons.audiotrack, size: 100, color: Colors.white12),
                        ),

                      // Efecto de desenfoque (Blur)
                      BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                        child: Container(color: Colors.black.withOpacity(0.6)),
                      ),

                      // Contenido de la Tarjeta
                      Padding(
                        padding: const EdgeInsets.all(25.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("ANÁLISIS FORENSE DIGITAL", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 14)),
                            const SizedBox(height: 30),

                            // SELLO GIGANTE
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                              decoration: BoxDecoration(
                                color: colorSello.withOpacity(0.15),
                                border: Border.all(color: colorSello, width: 4),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Column(
                                children: [
                                  Icon(iconoSello, size: 60, color: colorSello),
                                  const SizedBox(height: 10),
                                  Text(textoSello, style: TextStyle(color: colorSello, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                                ],
                              ),
                            ),

                            const SizedBox(height: 30),
                            Text(analisis['motivo'], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                            const Spacer(),

                            // Pie de página (Marca de agua)
                            const Divider(color: Colors.white30),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.fingerprint, color: Colors.cyanAccent, size: 16),
                                    SizedBox(width: 5),
                                    Text("Verificado con ForensIA", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                                  ],
                                ),
                                Text(widget.datosForense['hash_sha256'].toString().substring(0, 8).toUpperCase(), style: const TextStyle(color: Colors.white54, fontFamily: 'monospace', fontSize: 10)),
                              ],
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // BOTÓN PARA COMPARTIR
              _estaCompartiendo
                  ? const CircularProgressIndicator(color: Colors.cyanAccent)
                  : ElevatedButton.icon(
                onPressed: _compartirTarjeta,
                icon: const Icon(Icons.share, size: 28),
                label: const Text("COMPARTIR VEREDICTO", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  elevation: 10,
                  shadowColor: Colors.blueAccent.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}