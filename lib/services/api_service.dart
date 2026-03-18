import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  // Centralizamos la URL de tu Render
  static const String baseUrl = 'https://backend-forense-tesis.onrender.com';

  // ==========================================================
  // FUNCIÓN 1: ANALIZAR ARCHIVOS FÍSICOS (LOCALES)
  // ==========================================================
  static Future<Map<String, dynamic>> analizarEvidencia(String filePath) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/analizar'));
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      // Le damos 120 segundos de paciencia para que la IA despierte
      var response = await request.send().timeout(
        const Duration(seconds: 120),
        onTimeout: () {
          throw Exception('Los motores de IA están en hibernación. Por favor, intenta de nuevo en 30 segundos.');
        },
      );

      var responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        return json.decode(responseData);
      } else {
        throw Exception('El servidor respondió con código ${response.statusCode}: $responseData');
      }
    } catch (e) {
      throw Exception('Fallo en el laboratorio forense: $e');
    }
  }

  // ==========================================================
  // FUNCIÓN 2: NUEVA RUTA PARA HACKEAR ENLACES (URLs)
  // ==========================================================
  static Future<Map<String, dynamic>> analizarDesdeUrl(String url) async {
    try {
      var response = await http.post(
        Uri.parse('$baseUrl/analizar_url'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"url": url}),
      ).timeout(
        const Duration(seconds: 120),
        onTimeout: () {
          throw Exception('La extracción del video tardó demasiado. Intenta de nuevo.');
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error en el servidor: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Fallo en la extracción forense: $e');
    }
  }
}