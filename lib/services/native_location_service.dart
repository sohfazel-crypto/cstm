import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io' show Platform;
import '../utils/logger.dart';
import '../device/device_info_helper.dart';

/// Serviço nativo de rastreamento de localização (Kotlin)
/// Mais robusto que flutter_background_service, especialmente para MIUI
class NativeLocationService {
  static const MethodChannel _channel = MethodChannel('native_tracking');
  static const String tag = 'NativeLocationService';

  /// Inicia o rastreamento nativo
  /// apiUrl: URL da API para enviar localizações
  /// deviceId: ID único do dispositivo
  /// intervalSeconds: Intervalo entre capturas (em segundos)
  static Future<bool> startTracking({
    required String apiUrl,
    String? deviceId,
    String? deviceModel,
    int intervalSeconds = 600,
  }) async {
    try {
      if (!Platform.isAndroid) {
        AppLogger.warning(tag, 'Apenas Android suportado');
        return false;
      }

      // Obter deviceId se não fornecido
      final finalDeviceId = deviceId ?? await _getOrCreateDeviceId();
      
      // Obter deviceModel se não fornecido
      final finalDeviceModel = deviceModel ?? await DeviceInfoHelper.getDeviceModelName();

      AppLogger.info(tag, 'Iniciando rastreamento nativo...');
      AppLogger.info(tag, 'apiUrl: $apiUrl');
      AppLogger.info(tag, 'deviceId: $finalDeviceId');
      AppLogger.info(tag, 'deviceModel: $finalDeviceModel');
      AppLogger.info(tag, 'intervalSeconds: $intervalSeconds');

      final result = await _channel.invokeMethod('startTracking', {
        'apiUrl': apiUrl,
        'deviceId': finalDeviceId,
        'deviceModel': finalDeviceModel,
        'intervalSeconds': intervalSeconds,
      });

      if (result == true) {
        AppLogger.success(tag, 'Rastreamento nativo iniciado com sucesso');
        return true;
      } else {
        AppLogger.error(tag, 'Rastreamento nativo não iniciado (retornou false)');
        return false;
      }
    } on PlatformException catch (e) {
      AppLogger.error(tag, 'Erro ao iniciar rastreamento nativo: ${e.message}');
      return false;
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro inesperado ao iniciar rastreamento nativo', e, stack);
      return false;
    }
  }

  /// Para o rastreamento nativo
  static Future<bool> stopTracking() async {
    try {
      if (!Platform.isAndroid) {
        return false;
      }

      AppLogger.info(tag, 'Parando rastreamento nativo...');

      final result = await _channel.invokeMethod('stopTracking');

      if (result == true) {
        AppLogger.success(tag, 'Rastreamento nativo parado com sucesso');
        return true;
      } else {
        AppLogger.error(tag, 'Rastreamento nativo não parado (retornou false)');
        return false;
      }
    } on PlatformException catch (e) {
      AppLogger.error(tag, 'Erro ao parar rastreamento nativo: ${e.message}');
      return false;
    } catch (e) {
      AppLogger.error(tag, 'Erro inesperado ao parar rastreamento nativo', e);
      return false;
    }
  }

  /// Verifica se o rastreamento está rodando
  static Future<bool> isTrackingRunning() async {
    try {
      if (!Platform.isAndroid) {
        return false;
      }

      final result = await _channel.invokeMethod('isTrackingRunning');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      AppLogger.warning(tag, 'Erro ao verificar status: ${e.message}');
      return false;
    } catch (e) {
      AppLogger.warning(tag, 'Erro ao verificar status', e);
      return false;
    }
  }

  /// Obtém o último erro nativo
  static Future<String?> getLastNativeError() async {
    try {
      if (!Platform.isAndroid) {
        return null;
      }

      final result = await _channel.invokeMethod('getLastNativeError');
      return result as String?;
    } on PlatformException catch (e) {
      AppLogger.warning(tag, 'Erro ao obter último erro: ${e.message}');
      return null;
    } catch (e) {
      AppLogger.warning(tag, 'Erro ao obter último erro', e);
      return null;
    }
  }

  /// Obtém a última localização capturada pelo serviço nativo
  /// Tenta primeiro via MethodChannel (mais confiável), depois via SharedPreferences
  static Future<Map<String, dynamic>?> getLastLocation() async {
    try {
      if (!Platform.isAndroid) {
        return null;
      }

      // PRIMEIRA TENTATIVA: Via MethodChannel (lê diretamente do Kotlin)
      try {
        final result = await _channel.invokeMethod('getLastLocation');
        if (result != null && result is Map) {
          AppLogger.success(tag, '✅ Última localização obtida via MethodChannel: $result');
          return Map<String, dynamic>.from(result);
        }
        AppLogger.info(tag, 'MethodChannel retornou null, tentando SharedPreferences...');
      } catch (e) {
        AppLogger.warning(tag, 'Erro ao obter via MethodChannel, tentando SharedPreferences: $e');
      }

      // SEGUNDA TENTATIVA: Via SharedPreferences (fallback)
      final prefs = await SharedPreferences.getInstance();
      
      // DEBUG: Listar todas as chaves que começam com flutter.last
      final allKeys = prefs.getKeys();
      final relevantKeys = allKeys.where((key) => key.contains('flutter.last')).toList();
      AppLogger.info(tag, 'Chaves encontradas com "flutter.last": $relevantKeys');
      
      // Agora o Kotlin salva como String, então vamos ler como String e converter
      String? latStr = prefs.getString('flutter.last_latitude');
      String? lngStr = prefs.getString('flutter.last_longitude');
      String? accuracyStr = prefs.getString('flutter.last_accuracy');
      
      AppLogger.info(tag, 'Valores brutos lidos: latStr="$latStr", lngStr="$lngStr", accuracyStr="$accuracyStr"');
      
      double? lat = latStr != null && latStr.isNotEmpty ? double.tryParse(latStr) : null;
      double? lng = lngStr != null && lngStr.isNotEmpty ? double.tryParse(lngStr) : null;
      double? accuracy = accuracyStr != null && accuracyStr.isNotEmpty ? double.tryParse(accuracyStr) : null;
      
      // Fallback: tentar ler como double (para compatibilidade com versões antigas)
      if (lat == null) {
        try {
          lat = prefs.getDouble('flutter.last_latitude');
          AppLogger.info(tag, 'Tentativa fallback double para lat: $lat');
        } catch (e) {
          // Ignorar
        }
      }
      if (lng == null) {
        try {
          lng = prefs.getDouble('flutter.last_longitude');
          AppLogger.info(tag, 'Tentativa fallback double para lng: $lng');
        } catch (e) {
          // Ignorar
        }
      }
      if (accuracy == null) {
        try {
          accuracy = prefs.getDouble('flutter.last_accuracy');
        } catch (e) {
          // Ignorar
        }
      }
      
      // Fallback final: tentar ler como dynamic e converter
      if (lat == null || lng == null) {
        try {
          dynamic latValue = prefs.get('flutter.last_latitude');
          dynamic lngValue = prefs.get('flutter.last_longitude');
          
          AppLogger.info(tag, 'Tentativa fallback dynamic: latValue=$latValue (${latValue.runtimeType}), lngValue=$lngValue (${lngValue.runtimeType})');
          
          if (latValue != null && lat == null) {
            if (latValue is double) {
              lat = latValue;
            } else if (latValue is int) {
              lat = latValue.toDouble();
            } else if (latValue is String) {
              lat = double.tryParse(latValue);
            }
          }
          
          if (lngValue != null && lng == null) {
            if (lngValue is double) {
              lng = lngValue;
            } else if (lngValue is int) {
              lng = lngValue.toDouble();
            } else if (lngValue is String) {
              lng = double.tryParse(lngValue);
            }
          }
        } catch (e) {
          AppLogger.warning(tag, 'Erro ao ler como dynamic: $e');
        }
      }
      
      final timestamp = prefs.getInt('flutter.last_location_timestamp');
      final timestampStr = prefs.getString('flutter.last_location_timestamp_str');
      
      AppLogger.info(tag, 'Resultado final SharedPreferences: lat=$lat, lng=$lng, accuracy=$accuracy, timestamp=$timestamp, timestampStr="$timestampStr"');
      
      if (lat != null && lng != null && lat != 0.0 && lng != 0.0 && timestamp != null && timestamp > 0) {
        AppLogger.success(tag, '✅ Última localização encontrada via SharedPreferences: Lat=$lat, Lng=$lng, Timestamp=$timestamp');
        return {
          'latitude': lat,
          'longitude': lng,
          'accuracy': accuracy,
          'timestamp': timestamp,
          'timestamp_str': timestampStr,
        };
      }
      
      AppLogger.warning(tag, '⚠️ Última localização não encontrada ou inválida: lat=$lat, lng=$lng, timestamp=$timestamp');
      return null;
    } catch (e, stack) {
      AppLogger.error(tag, '❌ Erro ao obter última localização', e, stack);
      return null;
    }
  }

  /// Obtém estatísticas de envio (contador de envios bem-sucedidos e último tempo)
  static Future<Map<String, dynamic>?> getSendStats() async {
    try {
      if (!Platform.isAndroid) {
        return null;
      }

      final result = await _channel.invokeMethod('getSendStats');
      if (result != null && result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      AppLogger.warning(tag, 'Erro ao obter estatísticas: ${e.message}');
      return null;
    } catch (e) {
      AppLogger.warning(tag, 'Erro ao obter estatísticas', e);
      return null;
    }
  }

  /// Obtém ou cria device ID único
  static Future<String> _getOrCreateDeviceId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? deviceId = prefs.getString('device_id');
      
      if (deviceId == null || deviceId.isEmpty) {
        deviceId = '${DateTime.now().millisecondsSinceEpoch}_${(1000 + (9999 - 1000) * (DateTime.now().microsecond / 1000000)).round()}';
        await prefs.setString('device_id', deviceId);
        AppLogger.success(tag, 'Device ID gerado: $deviceId');
      }
      
      return deviceId;
    } catch (e) {
      AppLogger.error(tag, 'Erro ao obter device ID', e);
      return 'UNKNOWN_${DateTime.now().millisecondsSinceEpoch}';
    }
  }
}

