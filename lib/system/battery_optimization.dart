import 'package:permission_handler/permission_handler.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io' show Platform;
import '../utils/logger.dart';

/// Utilitário para gerenciar otimização de bateria
class BatteryOptimization {
  static const String tag = 'BATTERY';
  static const String packageName = 'com.consultomaq.tracker';

  /// Verifica se o app está ignorando otimização de bateria
  /// Retorna true se está "não otimizado" (ignorando otimização)
  /// Retorna false se está otimizado (pode ser encerrado pelo sistema)
  static Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      if (!Platform.isAndroid) {
        // iOS não tem otimização de bateria
        AppLogger.info(tag, 'iOS - sempre retorna true (não aplicável)');
        return true;
      }

      final status = await Permission.ignoreBatteryOptimizations.status;
      final isIgnoring = status.isGranted;

      AppLogger.info(tag, 'ignoringOptimizations=$isIgnoring');

      return isIgnoring;
    } catch (e, stack) {
      AppLogger.error(tag, 'Erro ao verificar otimização de bateria', e, stack);
      // Em caso de erro, assumir que está otimizado (mais seguro)
      return false;
    }
  }

  /// Abre a tela de configurações do Android para o usuário autorizar
  /// Tenta múltiplas abordagens para funcionar em diferentes fabricantes
  static Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      if (!Platform.isAndroid) {
        AppLogger.info(tag, 'iOS - não aplicável');
        return;
      }

      AppLogger.info(tag, 'Solicitando permissão para ignorar otimização de bateria...');

      // Método 1: Tentar usar permission_handler diretamente (funciona na maioria dos casos)
      try {
        final status = await Permission.ignoreBatteryOptimizations.status;
        if (status.isGranted) {
          AppLogger.success(tag, 'Permissão já concedida');
          return;
        }

        // Solicitar permissão com timeout
        final result = await Permission.ignoreBatteryOptimizations.request()
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                AppLogger.warning(tag, 'Timeout ao solicitar permissão');
                return PermissionStatus.denied;
              },
            );

        if (result.isGranted) {
          AppLogger.success(tag, 'Permissão concedida via permission_handler');
          return;
        }
      } catch (e) {
        AppLogger.warning(tag, 'Método 1 falhou: $e - tentando intent específica');
      }

      // Método 2: Intent específica do app (Android 6.0+)
      try {
        final intent = AndroidIntent(
          action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
          data: 'package:$packageName',
        );

        await intent.launch();
        AppLogger.success(tag, 'Intent específica aberta: REQUEST_IGNORE_BATTERY_OPTIMIZATIONS');
        return;
      } catch (e) {
        AppLogger.warning(tag, 'Método 2 falhou: $e - tentando fallback');
      }

      // Método 3: Abrir tela geral de otimização de bateria
      try {
        final intent = AndroidIntent(
          action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
        );

        await intent.launch();
        AppLogger.success(tag, 'Intent fallback aberta: IGNORE_BATTERY_OPTIMIZATION_SETTINGS');
        return;
      } catch (e) {
        AppLogger.warning(tag, 'Método 3 falhou: $e - tentando abrir configurações do app');
      }

      // Método 4: Abrir configurações do app (último recurso)
      try {
        final intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$packageName',
        );

        await intent.launch();
        AppLogger.success(tag, 'Configurações do app abertas - usuário deve ir em Bateria manualmente');
        return;
      } catch (e) {
        AppLogger.warning(tag, 'Método 4 falhou: $e - tentando métodos específicos para Xiaomi');
      }

      // Método 5: Métodos específicos para Xiaomi/MIUI (Redmi)
      try {
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        final manufacturer = androidInfo.manufacturer?.toLowerCase() ?? '';
        final brand = androidInfo.brand?.toLowerCase() ?? '';
        
        // Verificar se é Xiaomi/Redmi
        if (manufacturer.contains('xiaomi') || brand.contains('xiaomi') || 
            manufacturer.contains('redmi') || brand.contains('redmi')) {
          AppLogger.info(tag, 'Detectado dispositivo Xiaomi/Redmi - usando métodos específicos MIUI');
          
          // Tentar abrir configurações de bateria do MIUI
          try {
            final intent = AndroidIntent(
              action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
              data: 'package:$packageName',
              arguments: {'extra': 'battery'},
            );
            await intent.launch();
            AppLogger.success(tag, 'Configurações MIUI abertas');
            return;
          } catch (e) {
            AppLogger.warning(tag, 'Intent MIUI falhou: $e');
          }
          
          // Tentar abrir diretamente configurações de bateria do MIUI
          try {
            final intent = AndroidIntent(
              action: 'miui.intent.action.POWER_HIDE_MODE_APP_LIST',
              package: 'com.miui.powerkeeper',
            );
            await intent.launch();
            AppLogger.success(tag, 'Power Keeper MIUI aberto');
            return;
          } catch (e) {
            AppLogger.warning(tag, 'Power Keeper MIUI falhou: $e');
          }
        }
      } catch (e) {
        AppLogger.warning(tag, 'Método 5 (Xiaomi) falhou: $e');
      }

      // Se todos os métodos falharam
      AppLogger.error(tag, 'Todos os métodos falharam');
      throw Exception('Não foi possível abrir as configurações automaticamente. Por favor, vá em Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições');
    } catch (e, stack) {
      AppLogger.error(tag, 'ERRO ao abrir configurações de otimização de bateria', e, stack);
      // Não relançar - mostrar mensagem amigável ao usuário
      throw Exception('Não foi possível abrir as configurações automaticamente. Por favor, vá em Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições');
    }
  }

  /// Obtém mensagem de status amigável
  static Future<String> getStatusMessage() async {
    final isIgnoring = await isIgnoringBatteryOptimizations();
    
    if (isIgnoring) {
      return 'DESATIVADA (ok)';
    } else {
      return 'ATIVA (pode parar o rastreamento)';
    }
  }

  /// Obtém cor do status para UI
  static Future<Color> getStatusColor() async {
    final isIgnoring = await isIgnoringBatteryOptimizations();
    
    if (isIgnoring) {
      return Colors.green;
    } else {
      return Colors.orange;
    }
  }
}

