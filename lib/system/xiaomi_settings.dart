import 'package:android_intent_plus/android_intent.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;
import '../utils/logger.dart';

/// Utilitário para abrir configurações específicas do MIUI/HyperOS
class XiaomiSettings {
  static const String tag = 'XIAOMI_SETTINGS';
  static const String packageName = 'com.consultomaq.tracker';

  /// Abre configurações de Autostart do MIUI
  static Future<bool> openAutostartSettings() async {
    try {
      if (!Platform.isAndroid) {
        return false;
      }

      AppLogger.info(tag, 'Abrindo configurações de Autostart...');

      // Método 1: Intent específica do MIUI para Autostart
      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
          arguments: {
            'extra': 'autostart',
          },
        );
        await intent.launch();
        AppLogger.success(tag, 'Intent de Autostart aberta');
        return true;
      } catch (e) {
        AppLogger.warning(tag, 'Método 1 falhou: $e');
      }

      // Método 2: Intent específica do MIUI Security Center
      try {
        final intent = AndroidIntent(
          action: 'android.intent.action.MAIN',
          componentName: 'com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity',
        );
        await intent.launch();
        AppLogger.success(tag, 'MIUI Security Center aberto');
        return true;
      } catch (e) {
        AppLogger.warning(tag, 'Método 2 falhou: $e');
      }

      // Método 3: Intent alternativa do MIUI
      try {
        final intent = AndroidIntent(
          action: 'miui.intent.action.OP_AUTO_START',
          package: 'com.miui.securitycenter',
        );
        await intent.launch();
        AppLogger.success(tag, 'Intent alternativa MIUI aberta');
        return true;
      } catch (e) {
        AppLogger.warning(tag, 'Método 3 falhou: $e');
      }

      // Método 4: Fallback - abrir configurações do app
      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
        );
        await intent.launch();
        AppLogger.success(tag, 'Configurações do app abertas (fallback)');
        return true;
      } catch (e) {
        AppLogger.error(tag, 'Todos os métodos falharam: $e');
        return false;
      }
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro ao abrir Autostart', e, stack);
      return false;
    }
  }

  /// Abre configurações de Bateria (Sem restrições)
  static Future<bool> openBatterySaverSettings() async {
    try {
      if (!Platform.isAndroid) {
        return false;
      }

      AppLogger.info(tag, 'Abrindo configurações de Bateria...');

      // Método 1: Intent específica para otimização de bateria
      try {
        final intent = AndroidIntent(
          action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
          data: 'package:$packageName',
        );
        await intent.launch();
        AppLogger.success(tag, 'Intent de otimização de bateria aberta');
        return true;
      } catch (e) {
        AppLogger.warning(tag, 'Método 1 falhou: $e');
      }

      // Método 2: Tela geral de otimização de bateria
      try {
        final intent = AndroidIntent(
          action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
        );
        await intent.launch();
        AppLogger.success(tag, 'Tela geral de otimização aberta');
        return true;
      } catch (e) {
        AppLogger.warning(tag, 'Método 2 falhou: $e');
      }

      // Método 3: Configurações do app (usuário vai em Bateria manualmente)
      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
        );
        await intent.launch();
        AppLogger.success(tag, 'Configurações do app abertas (fallback)');
        return true;
      } catch (e) {
        AppLogger.error(tag, 'Todos os métodos falharam: $e');
        return false;
      }
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro ao abrir configurações de bateria', e, stack);
      return false;
    }
  }

  /// Abre configurações detalhadas do app
  static Future<bool> openAppDetailsSettings() async {
    try {
      if (!Platform.isAndroid) {
        return false;
      }

      AppLogger.info(tag, 'Abrindo configurações do app...');

      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
        );
        await intent.launch();
        AppLogger.success(tag, 'Configurações do app abertas');
        return true;
      } catch (e) {
        AppLogger.error(tag, 'Erro ao abrir configurações do app: $e');
        return false;
      }
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro ao abrir configurações do app', e, stack);
      return false;
    }
  }

  /// Abre configurações de permissões de segundo plano
  static Future<bool> openBackgroundActivitySettings() async {
    try {
      if (!Platform.isAndroid) {
        return false;
      }

      AppLogger.info(tag, 'Abrindo configurações de atividade em segundo plano...');

      // Método 1: Intent específica do MIUI para atividade em segundo plano
      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
          arguments: {
            'extra': 'background_activity',
          },
        );
        await intent.launch();
        AppLogger.success(tag, 'Configurações de segundo plano abertas');
        return true;
      } catch (e) {
        AppLogger.warning(tag, 'Método 1 falhou: $e');
      }

      // Método 2: Fallback - configurações do app
      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
        );
        await intent.launch();
        AppLogger.success(tag, 'Configurações do app abertas (fallback)');
        return true;
      } catch (e) {
        AppLogger.error(tag, 'Erro ao abrir configurações: $e');
        return false;
      }
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro ao abrir configurações de segundo plano', e, stack);
      return false;
    }
  }
}



