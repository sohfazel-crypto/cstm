import 'package:flutter/services.dart';

/// Classe para ler crashes nativos capturados pelo Android
class NativeCrashReader {
  static const MethodChannel _channel = MethodChannel('native_crash');

  /// Obtém o último crash nativo capturado
  /// Retorna null se não houver crash salvo
  static Future<String?> getLastNativeCrash() async {
    try {
      final String? crashText = await _channel.invokeMethod('getLastNativeCrash');
      return crashText;
    } on PlatformException catch (e) {
      print('[NativeCrashReader] Erro ao obter crash nativo: ${e.message}');
      return null;
    } catch (e) {
      print('[NativeCrashReader] Erro inesperado: $e');
      return null;
    }
  }

  /// Limpa o último crash nativo salvo
  static Future<bool> clearLastNativeCrash() async {
    try {
      final bool success = await _channel.invokeMethod('clearLastNativeCrash');
      return success;
    } on PlatformException catch (e) {
      print('[NativeCrashReader] Erro ao limpar crash nativo: ${e.message}');
      return false;
    } catch (e) {
      print('[NativeCrashReader] Erro inesperado: $e');
      return false;
    }
  }
}




