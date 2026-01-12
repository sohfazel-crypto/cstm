import 'package:device_info_plus/device_info_plus.dart';
import '../utils/logger.dart';

/// Helper para obter informações do dispositivo
class DeviceInfoHelper {
  static String? _cachedDeviceModel;
  static const String tag = 'DEVICE';

  /// Capitaliza primeira letra de uma string
  static String _capitalize(String str) {
    if (str.isEmpty) return str;
    return str[0].toUpperCase() + str.substring(1).toLowerCase();
  }

  /// Obtém o nome do modelo do dispositivo de forma amigável
  /// Funciona no background service (isolate)
  /// Retorna algo como "Samsung SM-S928B" ou "Motorola Moto G54"
  static Future<String> getDeviceModelName() async {
    // Retornar cache se já foi obtido (evita múltiplas chamadas no isolate)
    if (_cachedDeviceModel != null) {
      return _cachedDeviceModel!;
    }

    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;

      final manufacturer = androidInfo.manufacturer?.trim() ?? '';
      final model = androidInfo.model?.trim() ?? '';
      final brand = androidInfo.brand?.trim() ?? '';
      final device = androidInfo.device?.trim() ?? '';

      String deviceModel;

      // Tentar gerar nome amigável
      if (manufacturer.isNotEmpty && model.isNotEmpty) {
        // Formato: "Samsung SM-S928B"
        deviceModel = '${_capitalize(manufacturer)} $model';
      } else if (brand.isNotEmpty && model.isNotEmpty) {
        // Fallback: usar brand se manufacturer não estiver disponível
        deviceModel = '${_capitalize(brand)} $model';
      } else if (model.isNotEmpty) {
        // Apenas model disponível
        deviceModel = 'Android $model';
      } else if (device.isNotEmpty) {
        // Fallback para device
        deviceModel = 'Android $device';
      } else {
        // Último fallback
        deviceModel = 'Android Unknown';
      }

      // Cache do resultado
      _cachedDeviceModel = deviceModel;

      AppLogger.success(tag, 'device_model=$deviceModel');
      AppLogger.info(tag, 'manufacturer=$manufacturer, model=$model, brand=$brand, device=$device');

      return deviceModel;
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro ao obter device_model', e, stack);
      
      // Fallback seguro
      _cachedDeviceModel = 'Android Unknown';
      return _cachedDeviceModel!;
    }
  }

  /// Limpa o cache (útil para testes)
  static void clearCache() {
    _cachedDeviceModel = null;
  }
}





