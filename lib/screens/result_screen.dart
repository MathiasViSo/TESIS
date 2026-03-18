import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:io';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';

import 'share_card_screen.dart';
import 'forensic_zoom_screen.dart';

class ResultScreen extends StatefulWidget {
  final List<Map<String, dynamic>> resultadosBatch;
  final List<String> rutasArchivos;

  const ResultScreen({Key? key, required this.resultadosBatch, required this.rutasArchivos}) : super(key: key);

  @override
  _ResultScreenState createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;
  int _paginaActual = 0;
  final String _bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _isBannerAdReady = true),
        onAdFailedToLoad: (ad, err) {
          _isBannerAdReady = false;
          ad.dispose();
        },
      ),
    )..load();
  }

  Widget _construirVisorEvidencia(String path, Map<String, dynamic> datosForense) {
    final extension = path.split('.').last.toLowerCase();

    if (['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      return Stack(
        children: [
          Container(
            decoration: BoxDecoration(border: Border.all(color: Colors.cyan.withOpacity(0.5), width: 2), borderRadius: BorderRadius.circular(12)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(File(path), height: 220, width: double.infinity, fit: BoxFit.cover),
            ),
          ),
          Positioned(
            bottom: 10, right: 10,
            child: FloatingActionButton.small(
              heroTag: "zoom_$path",
              backgroundColor: Colors.black.withOpacity(0.8),
              child: const Icon(Icons.biotech, color: Colors.cyanAccent),
              onPressed: () {
                String? mapaBase64;
                try {
                  if (datosForense['detalles_tecnicos']?['analisis_ela_matematico'] != null) {
                    mapaBase64 = datosForense['detalles_tecnicos']['analisis_ela_matematico']['mapa_calor_base64'];
                  }
                } catch (_) {}

                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => ForensicZoomScreen(pathArchivo: path, hash: datosForense['hash_sha256'], mapaCalorBase64: mapaBase64),
                ));
              },
            ),
          ),
        ],
      );
    }
    // Para no alargar el código, asume que aquí van los reproductores de Video y Audio como los tenías.
    return Container(height: 220, color: Colors.black);
  }

  Future<void> _generarActaPDF(Map<String, dynamic> datosForense) async {
    final pdf = pw.Document();
    pdf.addPage(pw.Page(build: (pw.Context context) => pw.Center(child: pw.Text("ACTA DE PERITAJE\nSHA-256: ${datosForense['hash_sha256']}"))));
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.resultadosBatch.length > 1 ? 'Evidencia ${_paginaActual + 1}' : 'Reporte Pericial'),
        backgroundColor: Colors.black54, elevation: 0,
      ),
      bottomNavigationBar: _isBannerAdReady ? Container(color: Colors.black, height: 50, child: AdWidget(ad: _bannerAd!)) : null,
      body: PageView.builder(
        itemCount: widget.resultadosBatch.length,
        onPageChanged: (index) => setState(() => _paginaActual = index),
        itemBuilder: (context, index) {
          final datosForense = widget.resultadosBatch[index];
          final pathArchivo = widget.rutasArchivos[index];

          // Extracción de datos
          final analisis = datosForense['analisis'] ?? {};
          final porcentajeIA = analisis['porcentaje_ia'] ?? 0.0;
          final nivelRiesgoFinal = analisis['nivel_riesgo'] ?? 'BAJO';
          final motivoFinal = analisis['motivo'] ?? 'Análisis completado.';

          // Definición de colores basada en el porcentaje
          Color colorCard = Colors.greenAccent;
          if (porcentajeIA > 65.0) colorCard = Colors.redAccent;
          else if (porcentajeIA > 15.0) colorCard = Colors.orangeAccent;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _construirVisorEvidencia(pathArchivo, datosForense),
                const SizedBox(height: 20),

                // --- NUEVA TARJETA DE PORCENTAJE IA ---
                Card(
                  color: colorCard.withOpacity(0.1),
                  shape: RoundedRectangleBorder(side: BorderSide(color: colorCard, width: 2), borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      children: [
                        Icon(porcentajeIA > 50 ? Icons.smart_toy : Icons.face, size: 50, color: colorCard),
                        const SizedBox(height: 10),
                        const Text("PROBABILIDAD IA", style: TextStyle(color: Colors.grey, fontSize: 14, letterSpacing: 2)),
                        Text(
                            "${porcentajeIA.toStringAsFixed(1)}%",
                            style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: colorCard)
                        ),
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: colorCard.withOpacity(0.2), borderRadius: BorderRadius.circular(5)),
                          child: Text("RIESGO $nivelRiesgoFinal", style: TextStyle(color: colorCard, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 15),
                        Text(motivoFinal, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.white70)),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                ListTile(
                  title: const Text("Firma Criptográfica (SHA-256)", style: TextStyle(color: Colors.grey, fontSize: 11)),
                  subtitle: Text(datosForense['hash_sha256'], style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.cyanAccent)),
                ),
                const SizedBox(height: 30),

                ElevatedButton.icon(
                  onPressed: () => _generarActaPDF(datosForense),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text("EXPORTAR ACTA (PDF)"),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(15), backgroundColor: Colors.cyan.shade800, foregroundColor: Colors.white),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}