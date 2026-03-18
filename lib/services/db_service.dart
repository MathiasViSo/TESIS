import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';

class DbService {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('forensia_vault.db');
    return _database!;
  }

  static Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  static Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE casos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre_archivo TEXT,
        ruta_archivo TEXT,
        hash_sha256 TEXT,
        nivel_riesgo TEXT,
        fecha TEXT,
        json_crudo TEXT
      )
    ''');
  }

  // Guardar un nuevo caso
  static Future<void> insertarCaso(Map<String, dynamic> datosForense, String rutaArchivo) async {
    final db = await database;

    // Extraemos de forma segura el nivel de riesgo por si la API falla
    String riesgoExtraido = 'BAJO';
    if (datosForense['analisis'] != null && datosForense['analisis']['nivel_riesgo'] != null) {
      riesgoExtraido = datosForense['analisis']['nivel_riesgo'];
    }

    await db.insert('casos', {
      'nombre_archivo': datosForense['nombre_archivo'] ?? 'Evidencia',
      'ruta_archivo': rutaArchivo,
      'hash_sha256': datosForense['hash_sha256'] ?? 'Desconocido',
      'nivel_riesgo': riesgoExtraido,
      'fecha': DateTime.now().toIso8601String(),
      'json_crudo': json.encode(datosForense),
    });
  }

  // Obtener todos los casos
  static Future<List<Map<String, dynamic>>> obtenerCasos() async {
    final db = await database;
    return await db.query('casos', orderBy: 'fecha DESC');
  }

  // --- NUEVO: Borrar un solo caso ---
  static Future<void> borrarCaso(int id) async {
    final db = await database;
    await db.delete('casos', where: 'id = ?', whereArgs: [id]);
  }

  // Borrar todo el historial
  static Future<void> limpiarBoveda() async {
    final db = await database;
    await db.delete('casos');
  }
}