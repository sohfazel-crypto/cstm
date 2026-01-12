import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;

/// Armazena checkpoints do fluxo de inicialização
class CheckpointStore {
  static const String _keyCheckpoint = 'last_checkpoint';
  static const String _keyCheckpointTimestamp = 'last_checkpoint_timestamp';
  static const String _keyCheckpointAndroidSdk = 'last_checkpoint_android_sdk';

  /// Salva um checkpoint
  static Future<void> setCheckpoint(String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = DateTime.now().toIso8601String();
      
      // Obter versão do Android
      String androidSdk = 'Unknown';
      try {
        if (Platform.isAndroid) {
          final deviceInfo = DeviceInfoPlugin();
          final androidInfo = await deviceInfo.androidInfo;
          androidSdk = '${androidInfo.version.sdkInt} (${androidInfo.version.release})';
        }
      } catch (e) {
        androidSdk = 'Error: $e';
      }

      await prefs.setString(_keyCheckpoint, value);
      await prefs.setString(_keyCheckpointTimestamp, timestamp);
      await prefs.setString(_keyCheckpointAndroidSdk, androidSdk);

      print('[CheckpointStore] ✅ Checkpoint salvo: $value [Android: $androidSdk]');
    } catch (e) {
      print('[CheckpointStore] ❌ Erro ao salvar checkpoint: $e');
    }
  }

  /// Obtém o último checkpoint
  static Future<Map<String, String>?> getCheckpoint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final checkpoint = prefs.getString(_keyCheckpoint);
      
      if (checkpoint == null || checkpoint.isEmpty) {
        return null;
      }

      return {
        'value': checkpoint,
        'timestamp': prefs.getString(_keyCheckpointTimestamp) ?? 'Unknown',
        'androidSdk': prefs.getString(_keyCheckpointAndroidSdk) ?? 'Unknown',
      };
    } catch (e) {
      print('[CheckpointStore] ❌ Erro ao carregar checkpoint: $e');
      return null;
    }
  }

  /// Limpa o checkpoint
  static Future<void> clearCheckpoint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyCheckpoint);
      await prefs.remove(_keyCheckpointTimestamp);
      await prefs.remove(_keyCheckpointAndroidSdk);
      print('[CheckpointStore] ✅ Checkpoint limpo');
    } catch (e) {
      print('[CheckpointStore] ❌ Erro ao limpar checkpoint: $e');
    }
  }

  /// Verifica se há checkpoint salvo
  static Future<bool> hasCheckpoint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final checkpoint = prefs.getString(_keyCheckpoint);
      return checkpoint != null && checkpoint.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}





