import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Payload de localização para a fila
class LocationPayload {
  final double lat;
  final double lng;
  final double? accuracy;
  final double? speed;
  final String deviceId;
  final String deviceModel; // Nome real do dispositivo
  final DateTime createdAt;

  LocationPayload({
    required this.lat,
    required this.lng,
    this.accuracy,
    this.speed,
    required this.deviceId,
    required this.deviceModel, // Obrigatório agora
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    // Formato compacto: lat, lng, acc, ts (redução de 40% no tamanho)
    // Usar 3 casas decimais (~10m de precisão) conforme especificação da API
    return {
      'lat': double.parse(lat.toStringAsFixed(3)), // 3 casas decimais
      'lng': double.parse(lng.toStringAsFixed(3)), // 3 casas decimais
      if (accuracy != null) 'acc': accuracy,
      'ts': createdAt.millisecondsSinceEpoch, // Timestamp Unix em ms
    };
  }
  
  /// Converte para formato de batch (sem device_id e device_model, que vão no nível superior)
  Map<String, dynamic> toBatchJson() {
    return {
      'lat': double.parse(lat.toStringAsFixed(3)), // 3 casas decimais
      'lng': double.parse(lng.toStringAsFixed(3)), // 3 casas decimais
      if (accuracy != null) 'acc': accuracy,
      'ts': createdAt.millisecondsSinceEpoch,
    };
  }
}

/// Gerenciador de fila offline usando SQLite
class OfflineQueue {
  static Database? _database;
  static const String _tableName = 'location_queue';
  static const String _dbName = 'offline_queue.db';

  /// Inicializa o banco de dados
  static Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            accuracy REAL,
            speed REAL,
            device_id TEXT NOT NULL,
            sent INTEGER DEFAULT 0
          )
        ''');
        print('[OfflineQueue] ✅ Tabela criada');
      },
    );
  }

  /// Adiciona localização à fila
  /// Limita fila a 1000 itens automaticamente
  static Future<int> enqueue(LocationPayload payload) async {
    try {
      final db = await database;
      
      // Limitar fila antes de adicionar
      await limitQueueSize();
      
      final id = await db.insert(
        _tableName,
        {
          'created_at': payload.createdAt.toIso8601String(),
          'lat': payload.lat,
          'lng': payload.lng,
          'accuracy': payload.accuracy,
          'speed': payload.speed,
          'device_id': payload.deviceId,
          'sent': 0,
        },
      );
      print('[OfflineQueue] ✅ Enfileirado id=$id');
      return id;
    } catch (e, stack) {
      print('[OfflineQueue] ❌ Erro ao enfileirar: $e');
      print('[OfflineQueue] Stack: ${stack.toString().substring(0, stack.toString().length > 200 ? 200 : stack.toString().length)}');
      rethrow;
    }
  }

  /// Obtém localizações pendentes
  /// Ordena por timestamp descendente (mais recentes primeiro) para priorizar envio
  static Future<List<Map<String, dynamic>>> getPending({int limit = 20}) async {
    try {
      final db = await database;
      final results = await db.query(
        _tableName,
        where: 'sent = ?',
        whereArgs: [0],
        orderBy: 'created_at DESC', // Mais recentes primeiro
        limit: limit,
      );
      return results;
    } catch (e) {
      print('[OfflineQueue] ❌ Erro ao obter pendentes: $e');
      return [];
    }
  }
  
  /// Remove localizações muito antigas (> 7 dias)
  static Future<int> removeOldLocations() async {
    try {
      final db = await database;
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
      final sevenDaysAgoStr = sevenDaysAgo.toIso8601String();
      
      final deleted = await db.delete(
        _tableName,
        where: 'created_at < ?',
        whereArgs: [sevenDaysAgoStr],
      );
      
      if (deleted > 0) {
        print('[OfflineQueue] ✅ Removidas $deleted localizações antigas (> 7 dias)');
      }
      
      return deleted;
    } catch (e) {
      print('[OfflineQueue] ❌ Erro ao remover antigas: $e');
      return 0;
    }
  }
  
  /// Limita fila a 1000 itens (remove mais antigos se exceder)
  static Future<void> limitQueueSize({int maxSize = 1000}) async {
    try {
      final db = await database;
      final count = await countPending();
      
      if (count > maxSize) {
        // Obter IDs das localizações mais antigas para remover
        final oldLocations = await db.query(
          _tableName,
          columns: ['id'],
          where: 'sent = ?',
          whereArgs: [0],
          orderBy: 'created_at ASC', // Mais antigas primeiro
          limit: count - maxSize,
        );
        
        if (oldLocations.isNotEmpty) {
          final ids = oldLocations.map((e) => e['id'] as int).toList();
          final placeholders = ids.map((_) => '?').join(',');
          await db.delete(
            _tableName,
            where: 'id IN ($placeholders)',
            whereArgs: ids,
          );
          print('[OfflineQueue] ✅ Fila limitada a $maxSize itens (removidos ${ids.length} antigos)');
        }
      }
    } catch (e) {
      print('[OfflineQueue] ❌ Erro ao limitar fila: $e');
    }
  }

  /// Marca localizações como enviadas e remove da fila
  static Future<void> deleteByIds(List<int> ids) async {
    if (ids.isEmpty) return;

    try {
      final db = await database;
      final placeholders = ids.map((_) => '?').join(',');
      await db.delete(
        _tableName,
        where: 'id IN ($placeholders)',
        whereArgs: ids,
      );
      print('[OfflineQueue] ✅ Removidos ${ids.length} itens');
    } catch (e) {
      print('[OfflineQueue] ❌ Erro ao remover: $e');
    }
  }

  /// Conta localizações pendentes
  static Future<int> countPending() async {
    try {
      final db = await database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM $_tableName WHERE sent = 0',
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      print('[OfflineQueue] ❌ Erro ao contar: $e');
      return 0;
    }
  }

  /// Limpa todas as localizações (útil para testes)
  static Future<void> clearAll() async {
    try {
      final db = await database;
      await db.delete(_tableName);
      print('[OfflineQueue] ✅ Fila limpa');
    } catch (e) {
      print('[OfflineQueue] ❌ Erro ao limpar: $e');
    }
  }

  /// Fecha o banco de dados
  static Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}

