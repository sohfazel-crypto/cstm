import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io' show Platform;
import 'package:device_info_plus/device_info_plus.dart';
import 'ui/splash_screen.dart';
import 'diagnostics/diagnostics_store.dart';
import 'utils/logger.dart';

/// Salva checkpoint usando SharedPreferences diretamente (sem depender de outras classes)
Future<void> _saveCheckpointDirect(String value) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = DateTime.now().toIso8601String();
    await prefs.setString('last_checkpoint', value);
    await prefs.setString('last_checkpoint_timestamp', timestamp);
    
    // Obter Android SDK (sem import dinâmico que pode falhar)
    String androidSdk = 'Unknown';
    try {
      if (Platform.isAndroid) {
        // Usar device_info_plus diretamente
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        androidSdk = '${androidInfo.version.sdkInt} (${androidInfo.version.release})';
      }
    } catch (e) {
      androidSdk = 'Error: $e';
    }
    await prefs.setString('last_checkpoint_android_sdk', androidSdk);
    
    print('[CHECKPOINT] ✅ Salvo: $value [Android: $androidSdk]');
  } catch (e) {
    print('[CHECKPOINT] ❌ Erro ao salvar: $e');
  }
}

void main() {
  // CHECKPOINT MUITO CEDO - antes de qualquer coisa
  print('[MAIN] ========================================');
  print('[MAIN] APP INICIANDO - Android 16 Debug');
  print('[MAIN] ========================================');
  
  // Tentar salvar checkpoint ANTES de qualquer inicialização
  _saveCheckpointDirect('MAIN: entry point').catchError((e) {
    print('[MAIN] ❌ Erro ao salvar checkpoint inicial: $e');
  });
  
  // CAPTURA GLOBAL DE ERROS - runZonedGuarded
  // CRÍTICO: TUDO deve estar dentro da mesma zona para evitar "Zone mismatch"
  runZonedGuarded(() async {
    try {
      _saveCheckpointDirect('MAIN: inside runZonedGuarded').catchError((e) {
        print('[MAIN] ❌ Erro checkpoint runZonedGuarded: $e');
      });
      
      // PRIMEIRA LINHA: Inicializar Flutter binding DENTRO da zona
      print('[MAIN] Inicializando WidgetsFlutterBinding...');
      WidgetsFlutterBinding.ensureInitialized();
      print('[MAIN] ✅ WidgetsFlutterBinding OK');
      
      _saveCheckpointDirect('MAIN: WidgetsFlutterBinding OK').catchError((e) {
        print('[MAIN] ❌ Erro checkpoint binding: $e');
      });

      // Configurar orientação para retrato apenas
      print('[MAIN] Configurando orientação...');
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      print('[MAIN] ✅ Orientação OK');
      
      _saveCheckpointDirect('MAIN: SystemChrome OK').catchError((e) {
        print('[MAIN] ❌ Erro checkpoint SystemChrome: $e');
      });

      // Configurar FlutterError.onError (dentro da zona)
      print('[MAIN] Configurando FlutterError.onError...');
      FlutterError.onError = (FlutterErrorDetails details) {
        final errorMsg = details.exception.toString();
        final stackTrace = details.stack?.toString() ?? 'No stack trace';
        
        print('[MAIN] ❌ FlutterError capturado: $errorMsg');
        print('[MAIN] Stack completo:');
        print(stackTrace);
        
        FlutterError.presentError(details);
        
        // Salvar erro IMEDIATAMENTE com stack completo
        _handleError(
          'FlutterError',
          errorMsg,
          stackTrace, // Stack completo, sem truncar
          source: 'flutter_error',
        ).catchError((e) {
          print('[Main] ❌ Erro ao salvar FlutterError: $e');
        });
      };
      print('[MAIN] ✅ FlutterError.onError OK');

      // Configurar PlatformDispatcher.instance.onError (dentro da zona)
      print('[MAIN] Configurando PlatformDispatcher.onError...');
      PlatformDispatcher.instance.onError = (error, stack) {
        final errorMsg = error.toString();
        final stackTrace = stack.toString();
        
        print('[MAIN] ❌ PlatformDispatcher Error: $errorMsg');
        print('[MAIN] Stack completo:');
        print(stackTrace);
        
        // Salvar erro IMEDIATAMENTE com stack completo
        _handleError(
          'PlatformDispatcher Error',
          errorMsg,
          stackTrace, // Stack completo, sem truncar
          source: 'platform_dispatcher',
        ).catchError((e) {
          print('[Main] ❌ Erro ao salvar PlatformDispatcher error: $e');
        });
        return true; // Indica que o erro foi tratado
      };
      print('[MAIN] ✅ PlatformDispatcher.onError OK');
      
      _saveCheckpointDirect('MAIN: error handlers OK').catchError((e) {
        print('[MAIN] ❌ Erro checkpoint handlers: $e');
      });

      // NÃO inicializar serviço aqui - será inicializado apenas quando usuário clicar "Iniciar rastreamento"
      // Isso evita problemas no Android 14/16 que matam o processo se tentar inicializar serviço no startup
      print('[MAIN] ✅ Inicialização leve concluída - serviço será inicializado apenas ao clicar "Iniciar rastreamento"');

      // Chamar runApp DENTRO da mesma zona
      print('[MAIN] Chamando runApp...');
      _saveCheckpointDirect('MAIN: before runApp').catchError((e) {
        print('[MAIN] ❌ Erro checkpoint antes runApp: $e');
      });
      
      runApp(const MyApp());
      print('[MAIN] ✅ runApp chamado');
      
      _saveCheckpointDirect('MAIN: runApp OK').catchError((e) {
        print('[MAIN] ❌ Erro checkpoint após runApp: $e');
      });
    
      // NÃO iniciar serviço automaticamente no startup - apenas via botão ou BootReceiver
      // Android 14/16 pode matar o processo se tentar iniciar serviço no startup
      print('[MAIN] ✅ App iniciado - aguardando ação do usuário ou BootReceiver');
    } catch (e, stack) {
      // Catch dentro do runZonedGuarded - erro durante inicialização
      print('[MAIN] ❌ ERRO CRÍTICO dentro runZonedGuarded: $e');
      print('[MAIN] Stack: ${stack.toString().substring(0, stack.toString().length > 500 ? 500 : stack.toString().length)}');
      _saveCheckpointDirect('MAIN: FAILED - inside runZonedGuarded: ${e.toString().substring(0, e.toString().length > 50 ? 50 : e.toString().length)}').catchError((e2) {
        print('[MAIN] ❌ Erro ao salvar checkpoint crítico: $e2');
      });
      await _handleError(
        'Erro Crítico na Inicialização',
        e.toString(),
        stack.toString(),
        source: 'main_runZonedGuarded',
      );
    }
  }, (error, stack) async {
    // Catch final - qualquer erro não tratado
    final errorMsg = error.toString();
    final stackTrace = stack.toString();
    
    print('[MAIN] ❌ ERRO NÃO TRATADO no runZonedGuarded: $errorMsg');
    print('[MAIN] Stack completo:');
    print(stackTrace);
    
    _saveCheckpointDirect('MAIN: FAILED - unhandled: ${errorMsg.substring(0, errorMsg.length > 50 ? 50 : errorMsg.length)}').catchError((e) {
      print('[MAIN] ❌ Erro ao salvar checkpoint unhandled: $e');
    });
    
    // Salvar erro IMEDIATAMENTE com stack completo
    await _handleError(
      'Unhandled Exception',
      errorMsg,
      stackTrace, // Stack completo, sem truncar
      source: 'runZonedGuarded',
    );
  });
}

/// Trata erros e salva no diagnóstico
/// IMPORTANTE: stack deve ser completo, sem truncar
Future<void> _handleError(
  String title,
  String message,
  String stack, {
  String? source,
}) async {
  try {
    // Logar erro
    AppLogger.error(AppLogger.tagCRASH, 'Erro capturado: $title', message, StackTrace.fromString(stack));
    
    // Salvar checkpoint de erro
    _saveCheckpointDirect('ERROR: $title').catchError((e) {
      print('[Main] ❌ Erro ao salvar checkpoint de erro: $e');
    });
    
    // Salvar erro completo no diagnóstico (stack completo, sem truncar)
    await DiagnosticsStore.saveLastError(
      title,
      message,
      stack, // Stack completo, sem truncar
      source: source,
    );
    
    print('[Main] ✅ Erro salvo no diagnóstico: $title');
  } catch (e) {
    print('[Main] ❌ ERRO ao salvar diagnóstico: $e');
    // Tentar salvar pelo menos o erro de salvamento
    try {
      await DiagnosticsStore.saveLastError(
        'Erro ao Salvar Diagnóstico',
        'Falha ao salvar erro original: $e\n\nErro original: $title - $message',
        stack,
        source: 'diagnostics_save_error',
      );
    } catch (e2) {
      print('[Main] ❌ ERRO CRÍTICO: Não conseguiu salvar nem o erro de salvamento: $e2');
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tracker Consultomaq',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
