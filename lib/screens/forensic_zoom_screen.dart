import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'dart:io';
import 'dart:convert';

class ForensicZoomScreen extends StatefulWidget {
  final String pathArchivo;
  final String hash;
  final String? mapaCalorBase64;

  const ForensicZoomScreen({
    Key? key,
    required this.pathArchivo,
    required this.hash,
    this.mapaCalorBase64,
  }) : super(key: key);

  @override
  _ForensicZoomScreenState createState() => _ForensicZoomScreenState();
}

class _ForensicZoomScreenState extends State<ForensicZoomScreen> {
  bool _mostrarRayosX = false;

  @override
  Widget build(BuildContext context) {
    ImageProvider proveedorImagen;
    if (_mostrarRayosX && widget.mapaCalorBase64 != null) {
      proveedorImagen = MemoryImage(base64Decode(widget.mapaCalorBase64!));
    } else {
      proveedorImagen = FileImage(File(widget.pathArchivo));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(_mostrarRayosX ? "Mapa de Calor (ELA)" : "Inspección de Micropíxeles"),
        backgroundColor: _mostrarRayosX ? Colors.red.shade900 : Colors.black,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 15),
              child: Text("ID: ${widget.hash.substring(0, 8)}", style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontSize: 12)),
            ),
          )
        ],
      ),
      body: Stack(
        children: [
          PhotoView(
            imageProvider: proveedorImagen,
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 10,
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            loadingBuilder: (context, event) => const Center(child: CircularProgressIndicator()),
          ),

          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.cyanAccent.withOpacity(0.1), width: 0.5)),
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5),
                itemBuilder: (context, index) => Container(decoration: BoxDecoration(border: Border.all(color: Colors.white10, width: 0.2))),
              ),
            ),
          ),

          if (widget.mapaCalorBase64 != null)
            Positioned(
              top: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: _mostrarRayosX ? Colors.redAccent : Colors.cyanAccent)
                ),
                child: Row(
                  children: [
                    Icon(Icons.biotech, color: _mostrarRayosX ? Colors.redAccent : Colors.white54),
                    Switch(
                      value: _mostrarRayosX,
                      activeColor: Colors.redAccent,
                      inactiveThumbColor: Colors.grey,
                      onChanged: (val) => setState(() => _mostrarRayosX = val),
                    ),
                  ],
                ),
              ),
            ),

          Positioned(
            bottom: 30, left: 20, right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.cyanAccent.withOpacity(0.5))),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_mostrarRayosX ? Icons.warning_amber : Icons.zoom_in, color: _mostrarRayosX ? Colors.redAccent : Colors.cyanAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _mostrarRayosX
                          ? "Las zonas brillantes indican manipulación, parches (inpainting) o IA insertada."
                          : "Pellizca para zoom 10x. Busca inconsistencias en bordes y texturas.",
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}