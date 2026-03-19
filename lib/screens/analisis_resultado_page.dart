import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

// ============================================================
// 1. MODELO DE DATOS (BLINDADO CONTRA ERRORES DEL SERVIDOR)
// ============================================================
class AnalisisResult {
  final String nombreArchivo;
  final String hashSha256;
  final String tipoEvidencia;
  final double porcentajeIa;
  final String nivelRiesgo;
  final String motivo;
  final Map<String, double> desgloseUi;
  final Map<String, dynamic>? metadatosOcultos; // <--- NUEVA VARIABLE FORENSE

  AnalisisResult({
    required this.nombreArchivo,
    required this.hashSha256,
    required this.tipoEvidencia,
    required this.porcentajeIa,
    required this.nivelRiesgo,
    required this.motivo,
    required this.desgloseUi,
    this.metadatosOcultos, // <--- NUEVA VARIABLE
  });

  factory AnalisisResult.fromJson(Map<String, dynamic> json) {
    // --- EL ESCUDO FORENSE ---
    if (json.containsKey('error') && !json.containsKey('analisis')) {
      return AnalisisResult(
        nombreArchivo: json['nombre_archivo'] ?? 'Evidencia corrupta',
        hashSha256: 'Intervención fallida',
        tipoEvidencia: 'ERROR',
        porcentajeIa: 0.0,
        nivelRiesgo: 'ERROR',
        motivo: json['error'].toString(),
        desgloseUi: {},
        metadatosOcultos: null,
      );
    }

    // --- FLUJO NORMAL SEGURO ---
    final analisis = json['analisis'] as Map<String, dynamic>? ?? {};

    final Map<String, double> desgloseMap = {};
    if (analisis['desglose_ui'] != null) {
      final mapaMeticras = analisis['desglose_ui'] as Map<String, dynamic>;
      mapaMeticras.forEach((key, value) {
        desgloseMap[key] = (value as num?)?.toDouble() ?? 0.0;
      });
    }

    return AnalisisResult(
      nombreArchivo: json['nombre_archivo'] ?? 'Desconocido',
      hashSha256: json['hash_sha256'] ?? 'No disponible',
      tipoEvidencia: json['tipo_evidencia'] ?? 'Desconocido',
      porcentajeIa: (analisis['porcentaje_ia'] as num?)?.toDouble() ?? 0.0,
      nivelRiesgo: analisis['nivel_riesgo'] ?? 'ERROR',
      motivo: analisis['motivo'] ?? 'Error no especificado',
      desgloseUi: desgloseMap,
      // <--- ATRAPAMOS LOS METADATOS OCULTOS DESDE PYTHON
      metadatosOcultos: json['metadatos_ocultos'] != null
          ? Map<String, dynamic>.from(json['metadatos_ocultos'])
          : null,
    );
  }
}

// ============================================================
// 2. WIDGETS REUTILIZABLES DE LA UI FORENSE
// ============================================================

class RiskBadge extends StatelessWidget {
  final String riesgo;

  const RiskBadge({super.key, required this.riesgo});

  @override
  Widget build(BuildContext context) {
    Color color;
    String texto;
    switch (riesgo.toUpperCase()) {
      case 'ALTO':
        color = Colors.red.shade700;
        texto = "RIESGO CRÍTICO (IA Detectada)";
        break;
      case 'PREVENTIVO':
        color = Colors.orange.shade800;
        texto = "ANOMALÍA DETECTADA (Preventivo)";
        break;
      case 'BAJO':
        color = Colors.green.shade700;
        texto = "INTEGRIDAD CONFIRMADA (Humano)";
        break;
      default:
        color = Colors.grey;
        texto = "SIN VEREDICTO";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.security, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            texto,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class ForensicPieChart extends StatelessWidget {
  final double porcentajeIa;

  const ForensicPieChart({super.key, required this.porcentajeIa});

  @override
  Widget build(BuildContext context) {
    Color mainColor = porcentajeIa > 75
        ? Colors.red
        : porcentajeIa > 25
        ? Colors.orange
        : Colors.green;

    return SizedBox(
      height: 200,
      child: Stack(
        children: [
          PieChart(
            PieChartData(
              startDegreeOffset: 270,
              sectionsSpace: 4,
              centerSpaceRadius: 65,
              sections: [
                PieChartSectionData(
                  value: porcentajeIa,
                  color: mainColor,
                  radius: 20,
                  showTitle: false,
                ),
                PieChartSectionData(
                  value: 100 - porcentajeIa,
                  color: mainColor.withOpacity(0.1),
                  radius: 12,
                  showTitle: false,
                ),
              ],
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "${porcentajeIa.toStringAsFixed(1)}%",
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: mainColor, letterSpacing: -2),
                ),
                Text(
                  "SINTÉTICO",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: mainColor.withOpacity(0.6), letterSpacing: 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MetricProgressBar extends StatelessWidget {
  final String label;
  final double value;

  const MetricProgressBar({super.key, required this.label, required this.value});

  String _formatLabel(String rawLabel) {
    return rawLabel.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    Color barColor = value > 75
        ? Colors.redAccent
        : value > 40
        ? Colors.orangeAccent
        : Colors.blueAccent;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatLabel(label),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade400, letterSpacing: 0.5),
              ),
              Text(
                "${value.toStringAsFixed(1)}%",
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade400),
              ),
            ],
          ),
          const SizedBox(height: 5),
          LinearProgressIndicator(
            value: value / 100.0,
            color: barColor,
            backgroundColor: Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            minHeight: 8,
          ),
        ],
      ),
    );
  }
}

class TechInfoCard extends StatelessWidget {
  final AnalisisResult result;

  const TechInfoCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2C),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "METADATOS FORENSES (Rastreabilidad)",
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
          ),
          const SizedBox(height: 15),
          _buildInfoRow(Icons.file_present_rounded, "Archivo:", result.nombreArchivo),
          _buildInfoRow(Icons.category_rounded, "Tipo de Evidencia:", result.tipoEvidencia),
          _buildInfoRow(Icons.fingerprint_rounded, "Huella SHA-256:", result.hashSha256, isHash: true),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {bool isHash = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: isHash ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.grey, size: 18),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  fontFamily: isHash ? 'monospace' : null),
              maxLines: isHash ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 3. PANTALLA PRINCIPAL DE ENSAMBLADO FINAL
// ============================================================
class AnalisisResultadoPage extends StatelessWidget {
  final AnalisisResult resultadoReal;
  final String rutaArchivo;

  const AnalisisResultadoPage({
    super.key,
    required this.resultadoReal,
    required this.rutaArchivo
  });

  // --- LÓGICA DEL PANEL DESLIZANTE DE METADATOS ---
  void _mostrarMetadatos(BuildContext context, Map<String, dynamic> metadatos) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A27), // Adaptado a tu paleta oscura
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                children: [
                  Icon(Icons.manage_search, color: Colors.cyanAccent, size: 28),
                  SizedBox(width: 10),
                  Text("Datos Forenses Crudos", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              const Divider(color: Colors.white24, height: 30),
              Expanded(
                child: metadatos.isEmpty || metadatos.containsKey('aviso')
                    ? Center(
                    child: Text(
                        metadatos['aviso'] ?? "No se encontraron metadatos extraíbles.",
                        style: const TextStyle(color: Colors.white54, fontStyle: FontStyle.italic)
                    )
                )
                    : ListView.builder(
                  shrinkWrap: true,
                  itemCount: metadatos.length,
                  itemBuilder: (context, index) {
                    String clave = metadatos.keys.elementAt(index);
                    String valor = metadatos[clave].toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 15.0),
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(text: "$clave:\n", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.cyanAccent, fontSize: 13)),
                            TextSpan(text: valor, style: const TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'monospace')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- WIDGET FORENSE DE PREVISUALIZACIÓN ---
  Widget _buildPreviewEvidencia() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A27),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2A2A3D), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: const Color(0xFF2A2A3D),
            child: const Text(
              "VISTA PREVIA DE EVIDENCIA",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
          ),
          if (resultadoReal.tipoEvidencia == 'IMAGEN')
            Image.file(
              File(rutaArchivo),
              height: 250,
              width: double.infinity,
              fit: BoxFit.contain,
            )
          else if (resultadoReal.tipoEvidencia == 'AUDIO')
            Container(
              height: 150,
              alignment: Alignment.center,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.graphic_eq_rounded, size: 60, color: Colors.cyanAccent),
                  SizedBox(height: 10),
                  Text("EVIDENCIA ACÚSTICA", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                ],
              ),
            )
          else if (resultadoReal.tipoEvidencia == 'VIDEO')
              Container(
                height: 150,
                alignment: Alignment.center,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.movie_creation_rounded, size: 60, color: Colors.orangeAccent),
                    SizedBox(height: 10),
                    Text("EVIDENCIA EN VIDEO", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            else
              Container(
                height: 150,
                alignment: Alignment.center,
                child: const Icon(Icons.insert_drive_file_rounded, size: 60, color: Colors.grey),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainColor = resultadoReal.porcentajeIa > 75
        ? Colors.red
        : resultadoReal.porcentajeIa > 25
        ? Colors.orange
        : Colors.green;

    return Scaffold(
      backgroundColor: const Color(0xFF13131D),
      appBar: AppBar(
        title: const Text("FORENSIA REPORT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.5)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 20),

            // --- LA NUEVA PREVISUALIZACIÓN ---
            _buildPreviewEvidencia(),
            const SizedBox(height: 30),

            // ZONA 1: VEREDICTO VISUAL
            Center(child: ForensicPieChart(porcentajeIa: resultadoReal.porcentajeIa)),
            const SizedBox(height: 20),

            // ZONA 2: BADGE Y MOTIVO
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  RiskBadge(riesgo: resultadoReal.nivelRiesgo),
                  const SizedBox(height: 20),
                  Text(
                    resultadoReal.motivo,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 15, height: 1.4, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 35),
            const Divider(color: Color(0xFF1E1E2C), height: 1),

            // ZONA 3: DESGLOSE ANALÍTICO
            Container(
              width: double.infinity,
              color: const Color(0xFF1A1A27),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.analytics_rounded, color: mainColor, size: 22),
                      const SizedBox(width: 10),
                      const Text(
                        "DESGLOSE ANALÍTICO (Sub-métricas)",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (resultadoReal.desgloseUi.isEmpty)
                    const Text("No hay desglose técnico disponible.", style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic, fontSize: 13)),

                  ...resultadoReal.desgloseUi.entries.map((entry) {
                    return MetricProgressBar(label: entry.key, value: entry.value);
                  }).toList(),
                ],
              ),
            ),
            const Divider(color: Color(0xFF1E1E2C), height: 1),

            // ZONA 4: DATOS TÉCNICOS
            Padding(
              padding: const EdgeInsets.all(24),
              child: TechInfoCard(result: resultadoReal),
            ),

            // ==========================================
            // ZONA 5: EL BOTÓN DE METADATOS (MÓDULO NUEVO)
            // ==========================================
            if (resultadoReal.metadatosOcultos != null && resultadoReal.metadatosOcultos!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _mostrarMetadatos(context, resultadoReal.metadatosOcultos!),
                    icon: const Icon(Icons.code, color: Colors.cyanAccent),
                    label: const Text(
                        "Explorar Metadatos en Crudo",
                        style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E1E2C), // Combina con el TechInfoCard
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      side: const BorderSide(color: Colors.cyanAccent, width: 1.5),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
}