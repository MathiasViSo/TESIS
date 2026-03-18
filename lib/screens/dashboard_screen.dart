import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:async';
import 'package:lottie/lottie.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../services/api_service.dart';
import '../services/db_service.dart';
import 'history_screen.dart';

// Importamos la pantalla visual
import 'analisis_resultado_page.dart';

class ForensiaDashboard extends StatefulWidget {
  const ForensiaDashboard({super.key});

  @override
  _ForensiaDashboardState createState() => _ForensiaDashboardState();
}

class _ForensiaDashboardState extends State<ForensiaDashboard> {
  bool _cargandoAnalisis = false;
  String _mensajeCarga = "Preparando entorno seguro...";
  String _progresoLotes = "";
  Timer? _timerMensajes;

  // --- NUEVAS VARIABLES PARA ENLACES ---
  final TextEditingController _urlController = TextEditingController();
  bool _isLoadingLink = false;

  // Suscripción para escuchar archivos compartidos desde otras apps
  late StreamSubscription _intentDataStreamSubscription;

  // Anuncios
  InterstitialAd? _interstitialAd;
  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;

  final String _interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  final String _bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111'; // Banner de prueba

  @override
  void initState() {
    super.initState();
    _loadInterstitialAd();
    _loadBannerAd();

    // --- INTEGRACIÓN DE SHARE INTENT ---
    _intentDataStreamSubscription = ReceiveSharingIntent.instance.getMediaStream().listen((List<SharedMediaFile> value) {
      if (value.isNotEmpty) _procesarArchivosCompartidos(value);
    }, onError: (err) {
      print("Error al recibir archivo compartido en segundo plano: $err");
    });

    ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> value) {
      if (value.isNotEmpty) {
        Future.delayed(const Duration(seconds: 1), () {
          _procesarArchivosCompartidos(value);
        });
        ReceiveSharingIntent.instance.reset();
      }
    });
  }

  @override
  void dispose() {
    _timerMensajes?.cancel();
    _interstitialAd?.dispose();
    _bannerAd?.dispose();
    _intentDataStreamSubscription.cancel();
    _urlController.dispose(); // Liberamos memoria del controlador de texto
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
    );
    _bannerAd!.load();
  }

  void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _loadInterstitialAd();
            },
          );
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (err) => print('Error Interstitial: ${err.message}'),
      ),
    );
  }

  void _iniciarTextosDeCarga() {
    List<String> mensajes = [
      "Extrayendo metadatos y estructura...",
      "Buscando firmas algorítmicas (Sightengine)...",
      "Consultando redes neuronales híbridas...",
      "Calculando hashes SHA-256 de custodia..."
    ];
    int indice = 0;
    _mensajeCarga = mensajes[0];
    _timerMensajes = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted) {
        setState(() {
          indice++;
          _mensajeCarga = mensajes[indice % mensajes.length];
        });
      }
    });
  }

  // --- LÓGICA PARA ARCHIVOS COMPARTIDOS ---
  Future<void> _procesarArchivosCompartidos(List<SharedMediaFile> archivosCompartidos) async {
    setState(() {
      _cargandoAnalisis = true;
      _iniciarTextosDeCarga();
    });

    List<AnalisisResult> modelosForensesUI = [];

    try {
      for (int i = 0; i < archivosCompartidos.length; i++) {
        String path = archivosCompartidos[i].path;
        setState(() => _progresoLotes = "Analizando evidencia ${i + 1} de ${archivosCompartidos.length}");

        var decoded = await ApiService.analizarEvidencia(path);
        await DbService.insertarCaso(decoded, path);

        modelosForensesUI.add(AnalisisResult.fromJson(decoded));
      }

      _timerMensajes?.cancel();
      setState(() => _cargandoAnalisis = false);

      if (_interstitialAd != null) _interstitialAd!.show();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PageView.builder(
              itemCount: modelosForensesUI.length,
              itemBuilder: (context, index) {
                return AnalisisResultadoPage(
                  resultadoReal: modelosForensesUI[index],
                  rutaArchivo: archivosCompartidos[index].path,
                );
              },
            ),
          ),
        );
      }
    } catch (e) {
      _timerMensajes?.cancel();
      setState(() => _cargandoAnalisis = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error al analizar: $e")));
    }
  }

  // --- LÓGICA MANUAL (BOTÓN INICIAR ESCANEO) ---
  Future<void> _iniciarAnalisis() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'png', 'pdf', 'docx', 'mp3', 'wav', 'mp4', 'avi'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _cargandoAnalisis = true;
        _iniciarTextosDeCarga();
      });

      List<AnalisisResult> modelosForensesUI = [];

      try {
        for (int i = 0; i < result.files.length; i++) {
          String path = result.files[i].path!;
          setState(() => _progresoLotes = "Analizando evidencia ${i + 1} de ${result.files.length}");

          var decoded = await ApiService.analizarEvidencia(path);
          await DbService.insertarCaso(decoded, path);

          modelosForensesUI.add(AnalisisResult.fromJson(decoded));
        }

        _timerMensajes?.cancel();
        setState(() => _cargandoAnalisis = false);

        if (_interstitialAd != null) _interstitialAd!.show();

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PageView.builder(
                itemCount: modelosForensesUI.length,
                itemBuilder: (context, index) {
                  return AnalisisResultadoPage(
                    resultadoReal: modelosForensesUI[index],
                    rutaArchivo: result.files[index].path!,
                  );
                },
              ),
            ),
          );
        }
      } catch (e) {
        _timerMensajes?.cancel();
        setState(() => _cargandoAnalisis = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  // --- NUEVA LÓGICA: EXTRAER DESDE ENLACE ---
  Future<void> _analizarEnlace() async {
    final enlace = _urlController.text.trim();
    if (enlace.isEmpty) return;

    // Quitamos el foco del teclado
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoadingLink = true;
    });

    try {
      // Llamamos a la nueva ruta en la API
      var decoded = await ApiService.analizarDesdeUrl(enlace);

      // Guardamos el enlace en la base de datos como si fuera una ruta
      await DbService.insertarCaso(decoded, enlace);

      final resultado = AnalisisResult.fromJson(decoded);

      if (_interstitialAd != null) _interstitialAd!.show();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AnalisisResultadoPage(
              resultadoReal: resultado,
              rutaArchivo: enlace, // Mostramos el enlace en la UI
            ),
          ),
        );
        _urlController.clear(); // Limpiamos el input
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception:', '')),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLink = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ForensIA'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_special, color: Colors.cyanAccent),
            tooltip: 'Bóveda de Casos',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => HistoryScreen())),
          )
        ],
      ),
      bottomNavigationBar: _isBannerAdReady
          ? Container(
        color: Colors.black,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      )
          : null,
      body: SafeArea(
        // Cambiamos a SingleChildScrollView para evitar desbordamientos de pantalla con el teclado
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: _cargandoAnalisis
              ? SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: _buildPantallaCarga(),
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              const Text(
                "Herramienta Profesional de Peritaje",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.cyanAccent),
              ),
              const SizedBox(height: 10),
              const Text(
                "Selecciona uno o múltiples archivos multimedia y documentos para procesamiento por lotes.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 30),

              // BOTÓN PRINCIPAL DE ARCHIVOS
              InkWell(
                onTap: _iniciarAnalisis,
                borderRadius: BorderRadius.circular(25),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.cyan.shade800, Colors.blueGrey.shade900]),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [BoxShadow(color: Colors.cyan.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))]
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.document_scanner_rounded, size: 80, color: Colors.white),
                      SizedBox(height: 20),
                      Text('INICIAR ESCANEO', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
                      SizedBox(height: 10),
                      Text('Archivos locales del dispositivo', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // ==========================================
              // NUEVO MÓDULO: EXTRACCIÓN POR ENLACE
              // ==========================================
              const Text(
                'Extracción de evidencia en red:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _urlController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Pega enlace de TikTok, Facebook...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.link, color: Colors.cyanAccent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.blueGrey.shade900.withOpacity(0.5),
                ),
              ),
              const SizedBox(height: 15),
              _isLoadingLink
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(color: Colors.cyanAccent),
                ),
              )
                  : ElevatedButton.icon(
                onPressed: _analizarEnlace,
                icon: const Icon(Icons.cloud_download_outlined, color: Colors.white),
                label: const Text(
                  'Hackear Enlace y Analizar',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyan.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPantallaCarga() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.network(
            'https://lottie.host/8254c00d-953e-406a-9357-190b2e35f8c8/wS2iK4C0iY.json',
            width: 200, height: 200,
            errorBuilder: (context, error, stackTrace) => const CircularProgressIndicator(color: Colors.cyanAccent, strokeWidth: 6),
          ),
          const SizedBox(height: 20),
          Text(_progresoLotes, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 15),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Text(_mensajeCarga, key: ValueKey<String>(_mensajeCarga), style: const TextStyle(color: Colors.cyan, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}