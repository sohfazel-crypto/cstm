import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;

/// Utilitário para detectar fabricante e modelo do dispositivo
class DeviceVendor {
  static String? _manufacturer;
  static String? _model;
  static String? _brand;
  static bool? _isXiaomi;

  /// Verifica se o dispositivo é Xiaomi/Redmi/POCO
  static Future<bool> isXiaomi() async {
    if (_isXiaomi != null) {
      return _isXiaomi!;
    }

    try {
      if (!Platform.isAndroid) {
        _isXiaomi = false;
        return false;
      }

      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      
      _manufacturer = androidInfo.manufacturer?.toLowerCase() ?? '';
      _model = androidInfo.model?.toLowerCase() ?? '';
      _brand = androidInfo.brand?.toLowerCase() ?? '';

      // Verificar se é Xiaomi/Redmi/POCO
      final isXiaomi = _manufacturer!.contains('xiaomi') ||
          _manufacturer!.contains('redmi') ||
          _manufacturer!.contains('poco') ||
          _brand!.contains('xiaomi') ||
          _brand!.contains('redmi') ||
          _brand!.contains('poco');

      _isXiaomi = isXiaomi;
      return isXiaomi;
    } catch (e) {
      _isXiaomi = false;
      return false;
    }
  }

  /// Obtém o fabricante do dispositivo
  static Future<String> getManufacturer() async {
    if (_manufacturer != null) {
      return _manufacturer!;
    }

    try {
      if (!Platform.isAndroid) {
        return 'Unknown';
      }

      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      _manufacturer = androidInfo.manufacturer ?? 'Unknown';
      return _manufacturer!;
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Obtém o modelo do dispositivo
  static Future<String> getModel() async {
    if (_model != null) {
      return _model!;
    }

    try {
      if (!Platform.isAndroid) {
        return 'Unknown';
      }

      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      _model = androidInfo.model ?? 'Unknown';
      return _model!;
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Obtém informações completas do dispositivo
  static Future<Map<String, String>> getDeviceInfo() async {
    try {
      if (!Platform.isAndroid) {
        return {
          'manufacturer': 'Unknown',
          'model': 'Unknown',
          'brand': 'Unknown',
          'isXiaomi': 'false',
        };
      }

      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      
      final manufacturer = androidInfo.manufacturer ?? 'Unknown';
      final model = androidInfo.model ?? 'Unknown';
      final brand = androidInfo.brand ?? 'Unknown';
      final isXiaomi = await DeviceVendor.isXiaomi();

      return {
        'manufacturer': manufacturer,
        'model': model,
        'brand': brand,
        'isXiaomi': isXiaomi.toString(),
      };
    } catch (e) {
      return {
        'manufacturer': 'Unknown',
        'model': 'Unknown',
        'brand': 'Unknown',
        'isXiaomi': 'false',
      };
    }
  }

  /// Limpa o cache (útil para testes)
  static void clearCache() {
    _manufacturer = null;
    _model = null;
    _brand = null;
    _isXiaomi = null;
  }
}



