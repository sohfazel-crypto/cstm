import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;
import 'checkpoint_store.dart';
import '../device/device_info_helper.dart';

/// Armazena e recupera informações de diagnóstico e erros
class DiagnosticsStore {
  static const String _keyLastError = 'last_error';
  static const String _keyLastErrorTitle = 'last_error_title';
  static const String _keyLastErrorMessage = 'last_error_message';
  static const String _keyLastErrorStack = 'last_error_stack';
  static const String _keyLastErrorSource = 'last_error_source';
  static const String _keyLastErrorTimestamp = 'last_error_timestamp';
  static const String _keyLastErrorAndroidVersion = 'last_error_android_version';
  static const String _keyLastErrorCheckpoint = 'last_error_checkpoint';
  static const String _keyLastErrorDeviceModel = 'last_error_device_model';

  /// Salva o último erro crítico com informações completas
  static Future<void> saveLastError(
    String title,
    String message,
    String stack, {
    String? source,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // SEMPRE gerar timestamp novo - NUNCA fazer parse
      final timestamp = DateTime.now().toIso8601String();
      
      // Obter versão do Android
      String androidVersion = 'Unknown';
      try {
        if (Platform.isAndroid) {
          final deviceInfo = DeviceInfoPlugin();
          final androidInfo = await deviceInfo.androidInfo;
          androidVersion = '${androidInfo.version.sdkInt} (${androidInfo.version.release})';
        }
      } catch (e) {
        androidVersion = 'Error: $e';
      }

      // Obter device model
      String deviceModel = 'Unknown';
      try {
        deviceModel = await DeviceInfoHelper.getDeviceModelName();
      } catch (e) {
        deviceModel = 'Error: $e';
      }

      // Obter último checkpoint
      String checkpoint = 'Unknown';
      try {
        final checkpointData = await CheckpointStore.getCheckpoint();
        checkpoint = checkpointData?['value'] ?? 'Unknown';
      } catch (e) {
        checkpoint = 'Error: $e';
      }

      // Salvar stack COMPLETO (sem truncar)
      final fullStack = stack.toString();

      await prefs.setString(_keyLastError, 'true');
      await prefs.setString(_keyLastErrorTitle, title);
      await prefs.setString(_keyLastErrorMessage, message);
      await prefs.setString(_keyLastErrorStack, fullStack); // Stack completo
      await prefs.setString(_keyLastErrorSource, source ?? 'unknown');
      await prefs.setString(_keyLastErrorTimestamp, timestamp); // Sempre ISO8601, nunca parse
      await prefs.setString(_keyLastErrorAndroidVersion, androidVersion);
      await prefs.setString(_keyLastErrorCheckpoint, checkpoint);
      await prefs.setString(_keyLastErrorDeviceModel, deviceModel);

      print('[DiagnosticsStore] ✅ Erro salvo: $title');
      print('[DiagnosticsStore] Stack length: ${fullStack.length} chars');
    } catch (e) {
      print('[DiagnosticsStore] ❌ Erro ao salvar diagnóstico: $e');
    }
  }

  /// Carrega o último erro crítico
  static Future<Map<String, String>?> loadLastError() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasError = prefs.getString(_keyLastError);
      
      if (hasError != 'true') {
        return null;
      }

      return {
        'title': prefs.getString(_keyLastErrorTitle) ?? 'Erro desconhecido',
        'message': prefs.getString(_keyLastErrorMessage) ?? 'Sem mensagem',
        'stack': prefs.getString(_keyLastErrorStack) ?? 'Sem stack trace',
        'source': prefs.getString(_keyLastErrorSource) ?? 'unknown',
        'timestamp': prefs.getString(_keyLastErrorTimestamp) ?? 'Unknown', // NUNCA fazer parse
        'androidVersion': prefs.getString(_keyLastErrorAndroidVersion) ?? 'Unknown',
        'checkpoint': prefs.getString(_keyLastErrorCheckpoint) ?? 'Unknown',
        'deviceModel': prefs.getString(_keyLastErrorDeviceModel) ?? 'Unknown',
      };
    } catch (e) {
      print('[DiagnosticsStore] ❌ Erro ao carregar diagnóstico: $e');
      return null;
    }
  }

  /// Gera diagnóstico completo para copiar
  static Future<String> generateDiagnosticReport() async {
    try {
      final error = await loadLastError();
      if (error == null) {
        return 'Nenhum erro salvo.';
      }

      final buffer = StringBuffer();
      buffer.writeln('=== DIAGNÓSTICO COMPLETO ===');
      buffer.writeln('');
      buffer.writeln('Título: ${error['title']}');
      buffer.writeln('Mensagem: ${error['message']}');
      buffer.writeln('Origem: ${error['source']}');
      buffer.writeln('Checkpoint: ${error['checkpoint']}');
      buffer.writeln('Android SDK: ${error['androidVersion']}');
      buffer.writeln('Device Model: ${error['deviceModel']}');
      buffer.writeln('Timestamp: ${error['timestamp']}');
      buffer.writeln('');
      buffer.writeln('=== STACK TRACE ===');
      buffer.writeln(error['stack'] ?? 'Sem stack trace');
      buffer.writeln('');
      buffer.writeln('=== FIM DO DIAGNÓSTICO ===');

      return buffer.toString();
    } catch (e) {
      return 'Erro ao gerar relatório: $e';
    }
  }

  /// Limpa o último erro
  static Future<void> clearLastError() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyLastError);
      await prefs.remove(_keyLastErrorTitle);
      await prefs.remove(_keyLastErrorMessage);
      await prefs.remove(_keyLastErrorStack);
      await prefs.remove(_keyLastErrorSource);
      await prefs.remove(_keyLastErrorTimestamp);
      await prefs.remove(_keyLastErrorAndroidVersion);
      await prefs.remove(_keyLastErrorCheckpoint);
      await prefs.remove(_keyLastErrorDeviceModel);
      print('[DiagnosticsStore] ✅ Erro limpo');
    } catch (e) {
      print('[DiagnosticsStore] ❌ Erro ao limpar diagnóstico: $e');
    }
  }

  /// Verifica se há erro salvo
  static Future<bool> hasLastError() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyLastError) == 'true';
    } catch (e) {
      return false;
    }
  }
}

