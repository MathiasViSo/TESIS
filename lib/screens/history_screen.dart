import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import '../services/db_service.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _casosGuardados = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    final casos = await DbService.obtenerCasos();
    setState(() {
      _casosGuardados = casos;
      _cargando = false;
    });
  }

  void _abrirReporte(Map<String, dynamic> casoDb) {
    final Map<String, dynamic> datosOriginales = json.decode(casoDb['json_crudo']);
    final String rutaOriginal = casoDb['ruta_archivo'];

    // Validar si el archivo físico sigue existiendo en el teléfono
    if (!File(rutaOriginal).existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El archivo original ha sido movido o eliminado del dispositivo.'),
          backgroundColor: Colors.orange,
        ),
      );
      // Opcional: Podrías abrir el reporte de todas formas sin la imagen visible
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(
          resultadosBatch: [datosOriginales],
          rutasArchivos: [rutaOriginal],
        ),
      ),
    );
  }

  Future<void> _borrarCasoIndividual(int id) async {
    await DbService.borrarCaso(id);
    _cargarHistorial();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Evidencia eliminada.'), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bóveda de Casos', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blueGrey.shade900,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
            tooltip: 'Limpiar Bóveda Completa',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: Colors.grey.shade900,
                  title: const Text("VACIAR BÓVEDA", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  content: const Text("¿Estás absolutamente seguro? Esta acción borrará todo el registro pericial.", style: TextStyle(color: Colors.white70)),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("CANCELAR", style: TextStyle(color: Colors.cyanAccent))),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await DbService.limpiarBoveda();
                        _cargarHistorial();
                      },
                      child: const Text("VACIAR", style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
              );
            },
          )
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
          : _casosGuardados.isEmpty
          ? _buildEstadoVacio()
          : ListView.builder(
        padding: const EdgeInsets.all(15),
        itemCount: _casosGuardados.length,
        itemBuilder: (context, index) {
          final caso = _casosGuardados[index];
          final nivelRiesgo = caso['nivel_riesgo'] ?? 'BAJO';

          // --- NUEVA LÓGICA DE 3 COLORES ---
          Color colorRiesgo = Colors.greenAccent;
          IconData iconRiesgo = Icons.verified_user_rounded;

          if (nivelRiesgo == 'ALTO') {
            colorRiesgo = Colors.redAccent;
            iconRiesgo = Icons.warning_rounded;
          } else if (nivelRiesgo == 'PREVENTIVO' || nivelRiesgo == 'AMBIGUO') {
            colorRiesgo = Colors.orangeAccent;
            iconRiesgo = Icons.help_outline_rounded;
          }

          final fechaParsed = DateTime.parse(caso['fecha']);
          final fechaStr = "${fechaParsed.day}/${fechaParsed.month}/${fechaParsed.year} - ${fechaParsed.hour}:${fechaParsed.minute.toString().padLeft(2, '0')}";

          return Card(
            margin: const EdgeInsets.only(bottom: 15),
            color: Colors.black45,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: colorRiesgo.withOpacity(0.5), width: 1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(15),
              leading: Icon(iconRiesgo, color: colorRiesgo, size: 35),
              title: Text(caso['nombre_archivo'], style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 5),
                  Text("ID: ${caso['hash_sha256'].toString().substring(0, 10)}...", style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.cyanAccent)),
                  Text(fechaStr, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.white38),
                onPressed: () => _borrarCasoIndividual(caso['id']),
              ),
              onTap: () => _abrirReporte(caso),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEstadoVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_off_outlined, size: 80, color: Colors.grey.shade700),
          const SizedBox(height: 20),
          const Text("Bóveda Vacía", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          const Text("Tus peritajes se guardarán aquí de forma segura.", style: TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }
}