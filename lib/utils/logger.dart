import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;

/// Logger centralizado com tags fixas
class AppLogger {
  static const String tagLocationService = 'LocationService';
  static const String tagBG = 'BG';
  static const String tagFLUSH = 'FLUSH';
  static const String tagBOOT = 'BOOT';
  static const String tagAPI = 'API';
  static const String tagCRASH = 'CRASH';
  static const String tagUI = 'UI';
  static const String tagSTART = 'START';
  static const String tagPERM = 'PERM';
  
  static String? _androidVersion;
  
  /// Obtém versão do Android (cache)
  static Future<String> _getAndroidVersion() async {
    if (_androidVersion != null) return _androidVersion!;
    
    try {
      if (Platform.isAndroid) {
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        _androidVersion = '${androidInfo.version.sdkInt} (${androidInfo.version.release})';
        return _androidVersion!;
      }
    } catch (e) {
      _androidVersion = 'Unknown';
    }
    return _androidVersion ?? 'Unknown';
  }

  static Future<void> log(String tag, String message, {String? level, bool includeAndroidVersion = false}) async {
    final levelPrefix = level ?? 'INFO';
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    String androidInfo = '';
    if (includeAndroidVersion) {
      androidInfo = ' [Android: ${await _getAndroidVersion()}]';
    }
    print('[$tag] [$levelPrefix] [$timestamp]$androidInfo $message');
  }

  static Future<void> info(String tag, String message, {bool includeAndroidVersion = false}) async {
    await log(tag, message, level: 'INFO', includeAndroidVersion: includeAndroidVersion);
  }

  static void error(String tag, String message, [Object? error, StackTrace? stack]) {
    log(tag, message, level: 'ERROR');
    if (error != null) {
      print('[$tag] [ERROR] Exception: $error');
    }
    if (stack != null) {
      final stackStr = stack.toString();
      final truncated = stackStr.length > 300 
          ? '${stackStr.substring(0, 300)}...' 
          : stackStr;
      print('[$tag] [ERROR] Stack: $truncated');
    }
  }

  static Future<void> warning(String tag, String message, [Object? error, bool includeAndroidVersion = false]) async {
    await log(tag, message, level: 'WARN', includeAndroidVersion: includeAndroidVersion);
    if (error != null) {
      print('[$tag] [WARN] Exception: $error');
    }
  }

  static Future<void> success(String tag, String message, {bool includeAndroidVersion = false}) async {
    await log(tag, message, level: 'SUCCESS', includeAndroidVersion: includeAndroidVersion);
  }
}

