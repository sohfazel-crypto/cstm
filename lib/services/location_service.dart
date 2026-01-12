import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../storage/offline_queue.dart';
import '../network/api_client.dart';
import '../utils/logger.dart';
import '../device/device_info_helper.dart';
import '../diagnostics/diagnostics_store.dart';
import '../diagnostics/checkpoint_store.dart';

// Constantes
const String notificationChannelId = 'tracking_channel';
const String notificationChannelName = 'Rastreamento';
const int notificationId = 888;
const int locationUpdateIntervalSeconds = 600; // Intervalo de captura (10 minutos)
const int flushIntervalSeconds = 60; // Intervalo para flush da fila (1 minuto)

// OTIMIZAÇÃO BATERIA: Variáveis para filtro de duplicatas
double? _lastSentLat;
double? _lastSentLng;
DateTime? _lastSentTime;
const double minDistanceToSend = 10.0; // Não enviar se mudou menos de 10 metros
const Duration minTimeBetweenSends = Duration(minutes: 5); // Mínimo 5 minutos entre envios

// Instância global do plugin de notificações
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// Instância global de conectividade
final Connectivity _connectivity = Connectivity();

/// Gera ou recupera device_id único
Future<String> _getOrCreateDeviceId() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString('device_id');
    
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = '${DateTime.now().millisecondsSinceEpoch}_${(1000 + (9999 - 1000) * (DateTime.now().microsecond / 1000000)).round()}';
      await prefs.setString('device_id', deviceId);
      AppLogger.success(AppLogger.tagLocationService, 'Device ID gerado: $deviceId');
    }
    
    return deviceId;
  } catch (e) {
    AppLogger.error(AppLogger.tagLocationService, 'Erro ao obter device_id', e);
    return 'UNKNOWN_${DateTime.now().millisecondsSinceEpoch}';
  }
}

/// Verifica se há conectividade
Future<bool> _isOnline() async {
  try {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao verificar conectividade: $e');
    return false;
  }
}

/// Verifica permissão de notificação (Android 13+)
Future<bool> _checkNotificationPermission() async {
  try {
    if (await Permission.notification.isGranted) {
      return true;
    }
    final status = await Permission.notification.request();
    return status.isGranted;
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao verificar permissão de notificação: $e');
    return false; // Assumir que não tem permissão em caso de erro
  }
}

/// Inicializa o serviço de background
Future<void> initializeLocationService() async {
  try {
    // CHECKPOINT: Antes de configurar
    await CheckpointStore.setCheckpoint('START: before configure');
    await AppLogger.info(AppLogger.tagLocationService, 'Inicializando serviço...');
    
    // Inicializar notificações locais PRIMEIRO
    await _initializeNotifications();
    
    // Inicializar banco de dados offline
    await OfflineQueue.database;

    final service = FlutterBackgroundService();

    // CHECKPOINT: Antes de configure
    await CheckpointStore.setCheckpoint('START: configuring service');
    
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: notificationChannelId,
        initialNotificationTitle: 'Rastreamento Ativo',
        initialNotificationContent: 'Iniciando serviço...',
        foregroundServiceNotificationId: notificationId,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );

    // CHECKPOINT: Após configure
    await CheckpointStore.setCheckpoint('START: after configure');
    await AppLogger.success(AppLogger.tagLocationService, 'Serviço configurado com sucesso');
  } catch (e, stack) {
    final errorMsg = e.toString();
    final stackTrace = stack.toString();
    
    AppLogger.error(AppLogger.tagLocationService, 'ERRO ao configurar serviço', e, stack);
    await CheckpointStore.setCheckpoint('START: FAILED - configure: ${errorMsg.substring(0, errorMsg.length > 50 ? 50 : errorMsg.length)}');
    
    // Salvar erro completo no diagnóstico
    await DiagnosticsStore.saveLastError(
      'initializeLocationService failed',
      errorMsg,
      stackTrace, // Stack completo
      source: 'initialize_location_service',
    );
    
    rethrow;
  }
}

/// Inicializa o canal de notificações
Future<void> _initializeNotifications() async {
  try {
    // Usar ic_notification para inicialização (ícone branco para notificações)
    // O caminho deve ser sem @drawable/ - apenas o nome do recurso
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('ic_notification');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
    );

    // Criar canal de notificação para Android 8.0+
    // IMPORTANTE: Importance.max garante que a notificação não seja removida pelo sistema
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      notificationChannelId,
      notificationChannelName,
      description: 'Canal para notificações de rastreamento de localização',
      importance: Importance.max, // MÁXIMA importância para não ser removida
      playSound: false,
      enableVibration: false,
      showBadge: false,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    AppLogger.success(AppLogger.tagLocationService, 'Canal de notificação criado');
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagLocationService, 'Erro ao inicializar notificações', e, stack);
    rethrow;
  }
}

/// Cria notificação persistente (CRÍTICO - deve ser chamado ANTES de tudo)
Future<void> _createForegroundNotification({
  required String title,
  required String content,
  int? pendingCount,
}) async {
  try {
    String finalContent = content;
    if (pendingCount != null && pendingCount > 0) {
      finalContent += ' | Pendentes: $pendingCount';
    }

    // Usar ic_notification (ícone branco) para notificações - NUNCA usar ic_launcher
    // IMPORTANTE: Importance.max e Priority.max garantem que a notificação não seja removida
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      notificationChannelId,
      notificationChannelName,
      channelDescription: 'Notificação de rastreamento ativo',
      icon: 'ic_notification', // Ícone branco específico para notificações
      importance: Importance.max, // MÁXIMA importância - não pode ser removida
      priority: Priority.max, // MÁXIMA prioridade - não pode ser removida
      ongoing: true, // Notificação persistente
      autoCancel: false, // Nunca cancelar automaticamente
      showWhen: true,
      category: AndroidNotificationCategory.service, // Categoria de serviço
      visibility: NotificationVisibility.public, // Visível sempre
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      notificationId,
      title,
      finalContent,
      notificationDetails,
    );
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagLocationService, 'ERRO CRÍTICO ao criar notificação', e, stack);
    rethrow; // Relançar - notificação é crítica
  }
}

/// Atualiza a notificação
Future<void> _updateNotification({
  required String title,
  required String content,
  int? pendingCount,
}) async {
  try {
    await _createForegroundNotification(
      title: title,
      content: content,
      pendingCount: pendingCount,
    );
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao atualizar notificação: $e');
  }
}

/// Processa e envia localização (com fila offline)
/// lastNotificationContent: Lista mutável para armazenar último conteúdo da notificação
Future<void> _processLocation(
  ServiceInstance service,
  double lat,
  double lng,
  double? accuracy,
  double? speed,
  DateTime timestamp,
  String deviceId,
  String deviceModel, // Nome real do dispositivo
  List<String>? lastNotificationContent, // Para atualizar timer de notificação
) async {
  try {
    // OTIMIZAÇÃO BATERIA: Filtrar localizações duplicadas
    // Não enviar se localização mudou menos de 10 metros E foi há menos de 5 minutos
    if (_lastSentLat != null && _lastSentLng != null && _lastSentTime != null) {
      final distance = Geolocator.distanceBetween(
        _lastSentLat!,
        _lastSentLng!,
        lat,
        lng,
      );
      
      final timeSinceLastSend = timestamp.difference(_lastSentTime!);
      
      if (distance < minDistanceToSend && timeSinceLastSend < minTimeBetweenSends) {
        AppLogger.info(AppLogger.tagBG, 'Localização duplicada ignorada (distância: ${distance.toStringAsFixed(1)}m, tempo: ${timeSinceLastSend.inMinutes}min)');
        
        // Atualizar notificação mesmo assim (para mostrar que está ativo)
        if (lastNotificationContent != null) {
          lastNotificationContent[0] = 'Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)} (duplicada ignorada)';
        }
        
        return; // Não processar/enviar localização duplicada
      }
    }
    
    final payload = LocationPayload(
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      speed: speed,
      deviceId: deviceId,
      deviceModel: deviceModel, // Nome real do dispositivo
      createdAt: timestamp,
    );

    // Verificar conectividade PRIMEIRO
    bool isOnline = false;
    try {
      isOnline = await _isOnline().timeout(const Duration(seconds: 3));
    } catch (e) {
      AppLogger.warning(AppLogger.tagBG, 'Erro ao verificar conectividade - assumindo offline', e);
      isOnline = false;
    }
    
    if (!isOnline) {
      // SEM INTERNET - Salvar direto na fila
      final id = await OfflineQueue.enqueue(payload);
      final pending = await OfflineQueue.countPending();
      AppLogger.info(AppLogger.tagBG, 'enqueue offline (sem internet) id=$id pending=$pending');
    } else {
      // COM INTERNET - Tentar enviar
      try {
        final sent = await ApiClient.sendLocation(payload);
        
        if (sent) {
          AppLogger.info(AppLogger.tagBG, 'sent ok: lat=$lat, lng=$lng');
          
          // OTIMIZAÇÃO BATERIA: Atualizar última localização enviada (para filtro de duplicatas)
          _lastSentLat = lat;
          _lastSentLng = lng;
          _lastSentTime = timestamp;
        } else {
          // Falhou - salvar na fila
          final id = await OfflineQueue.enqueue(payload);
          final pending = await OfflineQueue.countPending();
          AppLogger.info(AppLogger.tagBG, 'enqueue offline (envio falhou) id=$id pending=$pending');
        }
      } catch (e) {
        // Qualquer exceção - salvar na fila
        AppLogger.warning(AppLogger.tagBG, 'Erro ao enviar - salvando na fila', e);
        final id = await OfflineQueue.enqueue(payload);
        final pending = await OfflineQueue.countPending();
        AppLogger.info(AppLogger.tagBG, 'enqueue offline (exceção) id=$id pending=$pending');
      }
    }

    // Atualizar notificação
    final pendingCount = await OfflineQueue.countPending();
    final notificationContent = 'Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)}';
    final finalContent = pendingCount > 0 
        ? '$notificationContent | Pendentes: $pendingCount'
        : notificationContent;
    
    // Atualizar último conteúdo para o timer de notificação
    if (lastNotificationContent != null) {
      lastNotificationContent[0] = finalContent;
    }
    
    if (service is AndroidServiceInstance) {
      try {
        await service.setForegroundNotificationInfo(
          title: "Rastreamento Ativo",
          content: finalContent,
        );
      } catch (e) {
        AppLogger.warning(AppLogger.tagLocationService, 'Erro atualizar notif serviço: $e');
      }
    }

    await _updateNotification(
      title: "Rastreamento Ativo",
      content: notificationContent,
      pendingCount: pendingCount,
    );

    // Enviar dados para UI
    try {
      service.invoke('updateLocation', {
        'latitude': lat,
        'longitude': lng,
        'accuracy': accuracy,
        'timestamp': timestamp.toIso8601String(),
        'pendingCount': pendingCount,
      });
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao enviar dados para UI: $e');
    }
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagLocationService, 'Erro processar localização', e, stack);
  }
}

/// Flush da fila offline
Future<void> _flushQueue(ServiceInstance service, String deviceModel) async {
  try {
    // Remover localizações muito antigas (> 7 dias)
    await OfflineQueue.removeOldLocations();
    
    // Limitar fila a 1000 itens
    await OfflineQueue.limitQueueSize();
    
    // Verificar conectividade
    bool isOnline = false;
    try {
      isOnline = await _isOnline().timeout(const Duration(seconds: 3));
    } catch (e) {
      AppLogger.warning(AppLogger.tagFLUSH, 'Erro ao verificar conectividade', e);
      return;
    }
    
    if (!isOnline) {
      return; // Sem internet - não tentar flush
    }

    // Obter localizações pendentes (limitado a 20 para batch)
    final pending = await OfflineQueue.getPending(limit: 20);
    if (pending.isEmpty) {
      return;
    }

    AppLogger.info(AppLogger.tagFLUSH, 'Iniciando envio em batch de ${pending.length} pendências...');

    // Converter para LocationPayload
    final List<LocationPayload> payloads = [];
    final List<int> itemIds = [];
    
    for (final item in pending) {
      try {
        final payload = LocationPayload(
          lat: item['lat'] as double,
          lng: item['lng'] as double,
          accuracy: item['accuracy'] as double?,
          speed: item['speed'] as double?,
          deviceId: item['device_id'] as String,
          deviceModel: deviceModel, // Usar device_model atual
          createdAt: DateTime.parse(item['created_at'] as String),
        );
        
        payloads.add(payload);
        itemIds.add(item['id'] as int);
      } catch (e) {
        AppLogger.error(AppLogger.tagFLUSH, 'Erro ao converter item para payload', e);
      }
    }

    if (payloads.isEmpty) {
      return;
    }

    // Enviar em batch usando endpoint /batch
    final processedCount = await ApiClient.sendBatch(payloads);
    
    // Remover apenas os itens processados (baseado na resposta da API)
    if (processedCount > 0) {
      final idsToRemove = itemIds.take(processedCount).toList();
      await OfflineQueue.deleteByIds(idsToRemove);
      AppLogger.success(AppLogger.tagFLUSH, 'Batch enviado: $processedCount/${payloads.length} processadas');
    } else {
      AppLogger.warning(AppLogger.tagFLUSH, 'Nenhuma localização processada no batch');
    }

    final remaining = await OfflineQueue.countPending();
    if (remaining > 0) {
      AppLogger.info(AppLogger.tagFLUSH, 'Remaining: $remaining');
    } else {
      AppLogger.success(AppLogger.tagFLUSH, 'Fila vazia');
    }

    // Atualizar notificação
    if (service is AndroidServiceInstance) {
      try {
        final content = remaining > 0 
            ? 'Enviando pendências... ($remaining restantes)'
            : 'Rastreamento ativo';
        await service.setForegroundNotificationInfo(
          title: "Rastreamento Ativo",
          content: content,
        );
      } catch (e) {
        AppLogger.warning(AppLogger.tagLocationService, 'Erro atualizar notif: $e');
      }
    }
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagFLUSH, 'Erro no flush', e, stack);
  }
}

/// Captura e processa localização
Future<void> _captureAndSendLocation(
  ServiceInstance service, 
  String deviceId, 
  String deviceModel,
  List<String>? lastNotificationContent,
) async {
  try {
    // Verificar permissão
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      AppLogger.warning(AppLogger.tagLocationService, 'Sem permissão de localização');
      if (service is AndroidServiceInstance) {
        try {
          await service.setForegroundNotificationInfo(
            title: "Rastreamento Ativo",
            content: "Sem permissão de localização",
          );
        } catch (_) {}
      }
      await _updateNotification(
        title: "Rastreamento Ativo",
        content: "Sem permissão de localização",
      );
      return;
    }

    // Verificar GPS
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      AppLogger.warning(AppLogger.tagLocationService, 'GPS desligado');
      if (service is AndroidServiceInstance) {
        try {
          await service.setForegroundNotificationInfo(
            title: "Rastreamento Ativo",
            content: "GPS desligado - Ative o GPS",
          );
        } catch (_) {}
      }
      if (lastNotificationContent != null) {
        lastNotificationContent[0] = "GPS desligado - Ative o GPS";
      }
      await _updateNotification(
        title: "Rastreamento Ativo",
        content: "GPS desligado",
      );
      return;
    }

    // Obter localização
    // OTIMIZAÇÃO BATERIA: Usar precisão medium (economiza 30-50% bateria)
    // LocationAccuracy.high força GPS de alta precisão, consumindo muita bateria
    // LocationAccuracy.medium usa precisão balanceada (~50m), suficiente para rastreamento
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium, // Reduzido de high para medium (equivalente a balanced)
      timeLimit: const Duration(seconds: 10), // Reduzido de 20s para 10s
    );

    final lat = position.latitude;
    final lng = position.longitude;
    final accuracy = position.accuracy;
    final speed = position.speed;
    final timestamp = DateTime.now();

    // Log detalhado
    AppLogger.info(AppLogger.tagBG, 'lat=$lat, lng=$lng, accuracy=$accuracy, time=${timestamp.toIso8601String()}');

    // Processar localização
    await _processLocation(service, lat, lng, accuracy, speed, timestamp, deviceId, deviceModel, lastNotificationContent);
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagLocationService, 'Erro capturar localização', e, stack);
    
    if (service is AndroidServiceInstance) {
      try {
        await service.setForegroundNotificationInfo(
          title: "Rastreamento Ativo",
          content: "Erro ao obter localização",
        );
      } catch (_) {}
    }
    
    try {
      await _updateNotification(
        title: "Rastreamento Ativo",
        content: "Erro: ${e.toString().substring(0, e.toString().length > 30 ? 30 : e.toString().length)}",
      );
    } catch (_) {}
  }
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  // Background isolate - usar DartPluginRegistrant, NÃO WidgetsFlutterBinding
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // ENVOLVER TUDO EM TRY-CATCH PARA NUNCA CRASHAR
  try {
    AppLogger.info(AppLogger.tagLocationService, '=== SERVIÇO INICIADO ===');
    AppLogger.info(AppLogger.tagLocationService, 'Timestamp: ${DateTime.now().toIso8601String()}');
    
    // CRÍTICO: Criar notificação IMEDIATAMENTE, ANTES de qualquer coisa
    // Android 16 mata o processo se não criar notificação em tempo hábil
    try {
      if (service is AndroidServiceInstance) {
        AppLogger.info(AppLogger.tagLocationService, 'Configurando Foreground Service...');
        
        // 1. setAsForegroundService PRIMEIRO (sem delay)
        try {
          await service.setAsForegroundService();
          AppLogger.success(AppLogger.tagLocationService, 'setAsForegroundService OK');
        } catch (e, stack) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro setAsForegroundService', e, stack);
          // Continuar mesmo com erro - tentar criar notificação
        }
        
        // 2. Criar notificação do serviço IMEDIATAMENTE
        try {
          await service.setForegroundNotificationInfo(
            title: "Rastreamento Ativo",
            content: "Iniciando...",
          );
          AppLogger.success(AppLogger.tagLocationService, 'Notificação do serviço criada');
        } catch (e, stack) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro ao criar notificação do serviço', e, stack);
          // Continuar - tentar criar notificação local
        }
      }

      // 3. Criar notificação local TAMBÉM (backup)
      try {
        await _createForegroundNotification(
          title: "Rastreamento Ativo",
          content: "Iniciando...",
        );
        AppLogger.success(AppLogger.tagLocationService, 'Notificação local criada');
      } catch (e, stack) {
        AppLogger.error(AppLogger.tagLocationService, 'ERRO CRÍTICO ao criar notificação local', e, stack);
        // Se não conseguir criar notificação, parar serviço
        try {
          service.stopSelf();
        } catch (_) {}
        return;
      }
    } catch (e, stack) {
      AppLogger.error(AppLogger.tagCRASH, 'ERRO CRÍTICO ao criar notificações', e, stack);
      try {
        service.stopSelf();
      } catch (_) {}
      return;
    }

    // Inicializar Flutter no background isolate
    // CRÍTICO: Background isolate usa APENAS DartPluginRegistrant, NÃO WidgetsFlutterBinding
    // WidgetsFlutterBinding é apenas para UI isolate (main.dart)
    bool flutterInitialized = false;
    try {
      for (int i = 0; i < 3; i++) {
        try {
          // Background isolate - apenas DartPluginRegistrant
          DartPluginRegistrant.ensureInitialized();
          flutterInitialized = true;
          AppLogger.success(AppLogger.tagLocationService, 'Flutter inicializado (tentativa ${i + 1})');
          break;
        } catch (e) {
          AppLogger.warning(AppLogger.tagLocationService, 'Erro Flutter (tentativa ${i + 1}): $e');
          if (i < 2) {
            await Future.delayed(const Duration(milliseconds: 300));
          }
        }
      }
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao inicializar Flutter: $e');
    }

    // Obter device_id
    String deviceId = 'UNKNOWN';
    try {
      deviceId = await _getOrCreateDeviceId();
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao obter device_id: $e');
    }

    // Obter device_model (nome real do dispositivo)
    // IMPORTANTE: Chamar APÓS Flutter estar inicializado
    String deviceModel = 'Android Unknown';
    if (flutterInitialized) {
      try {
        // Timeout de 5 segundos para evitar travar
        deviceModel = await DeviceInfoHelper.getDeviceModelName()
            .timeout(const Duration(seconds: 5), onTimeout: () {
          AppLogger.warning(AppLogger.tagLocationService, 'Timeout ao obter device_model - usando fallback');
          return 'Android Unknown';
        });
        AppLogger.success(AppLogger.tagLocationService, 'device_model=$deviceModel');
      } catch (e, stack) {
        AppLogger.error(AppLogger.tagLocationService, 'Erro ao obter device_model', e, stack);
        // Continuar com fallback - NÃO crashar
      }
    } else {
      AppLogger.warning(AppLogger.tagLocationService, 'Flutter não inicializado - usando fallback para device_model');
    }

    // Configurar handlers
    Timer? locationTimer;
    Timer? flushTimer;
    Timer? notificationTimer; // Timer para garantir notificação sempre presente
    bool running = true;
    
    // Variável para armazenar último conteúdo da notificação (deve ser declarada ANTES de usar)
    final lastNotificationContent = <String>["Rastreamento Ativo"]; // Usar lista para permitir mutação

    try {
      service.on('stopService').listen((event) {
        AppLogger.info(AppLogger.tagLocationService, 'PARANDO SERVIÇO');
        running = false;
        locationTimer?.cancel();
        flushTimer?.cancel();
        notificationTimer?.cancel(); // Cancelar timer de notificação
        try {
          service.stopSelf();
        } catch (e) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro ao parar serviço', e);
        }
      });
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao configurar handler stop: $e');
    }

    // Primeira captura (com delay pequeno para estabilizar)
    Future.delayed(const Duration(seconds: 2), () async {
      if (running) {
        try {
          await _captureAndSendLocation(service, deviceId, deviceModel, lastNotificationContent);
        } catch (e) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro primeira captura', e);
        }
      }
    });

    // Timer periódico para captura
    locationTimer = Timer.periodic(
      const Duration(seconds: locationUpdateIntervalSeconds),
      (timer) async {
        if (!running) {
          AppLogger.info(AppLogger.tagLocationService, 'Timer cancelado');
          timer.cancel();
          return;
        }

        try {
          AppLogger.info(AppLogger.tagLocationService, 'Timer: ${DateTime.now().toString().substring(11, 19)}');
          await _captureAndSendLocation(service, deviceId, deviceModel, lastNotificationContent);
        } catch (e) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro no timer de captura', e);
        }
      },
    );

    // Timer periódico para flush
    flushTimer = Timer.periodic(
      const Duration(seconds: flushIntervalSeconds),
      (timer) async {
        if (!running) {
          timer.cancel();
          return;
        }

        try {
          await _flushQueue(service, deviceModel);
        } catch (e) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro no flush timer', e);
        }
      },
    );

    // Flush inicial
    Future.delayed(const Duration(seconds: 5), () async {
      if (running) {
        try {
          await _flushQueue(service, deviceModel);
        } catch (e) {
          AppLogger.warning(AppLogger.tagLocationService, 'Erro no flush inicial: $e');
        }
      }
    });

    // Timer para garantir notificação sempre presente (especialmente para Redmi/Xiaomi)
    // OTIMIZAÇÃO BATERIA: Reduzido de 30s para 2 minutos (economiza 5-10% bateria)
    // Recria a notificação a cada 2 minutos para garantir que não seja removida
    notificationTimer = Timer.periodic(
      const Duration(minutes: 2), // Recriar a cada 2 minutos (reduzido de 30s)
      (timer) async {
        if (!running) {
          AppLogger.info(AppLogger.tagLocationService, 'Notification timer cancelado');
          timer.cancel();
          return;
        }

        try {
          // Recriar notificação para garantir que esteja sempre presente
          // Isso é especialmente importante para Redmi/Xiaomi que podem remover notificações
          await _createForegroundNotification(
            title: "Rastreamento Ativo",
            content: lastNotificationContent[0],
          );
          
          // Também atualizar notificação do serviço
          if (service is AndroidServiceInstance) {
            try {
              await service.setForegroundNotificationInfo(
                title: "Rastreamento Ativo",
                content: lastNotificationContent[0],
              );
            } catch (e) {
              AppLogger.warning(AppLogger.tagLocationService, 'Erro ao atualizar notificação do serviço no timer: $e');
            }
          }
          
          AppLogger.info(AppLogger.tagLocationService, 'Notificação recriada (garantia de permanência)');
        } catch (e) {
          AppLogger.error(AppLogger.tagLocationService, 'Erro ao recriar notificação no timer', e);
        }
      },
    );

    AppLogger.success(AppLogger.tagLocationService, 'Timer iniciado - Capturando a cada ${locationUpdateIntervalSeconds ~/ 60} minutos');
    AppLogger.success(AppLogger.tagLocationService, 'Flush timer iniciado - A cada ${flushIntervalSeconds}s');
    AppLogger.success(AppLogger.tagLocationService, 'Notification timer iniciado - Recriando notificação a cada 2 minutos');
  } catch (e, stack) {
    // CATCH FINAL - nunca deixar exceção não tratada
    final errorMessage = e.toString();
    final stackTrace = stack.toString();
    
    print('[onStart] ❌ ERRO FATAL: $errorMessage');
    print('[onStart] Stack completo:');
    print(stackTrace);
    
    AppLogger.error(AppLogger.tagCRASH, 'ERRO FATAL no onStart - NUNCA DEVERIA ACONTECER', e, stack);
    
    // Salvar checkpoint de erro
    try {
      await CheckpointStore.setCheckpoint('BG: FAILED - onStart fatal: ${errorMessage.substring(0, errorMessage.length > 50 ? 50 : errorMessage.length)}');
    } catch (checkpointError) {
      print('[onStart] ❌ Erro ao salvar checkpoint: $checkpointError');
    }
    
    // Salvar erro completo no diagnóstico (stack completo, sem truncar)
    try {
      await DiagnosticsStore.saveLastError(
        'BackgroundService Fatal Error',
        errorMessage,
        stackTrace, // Stack completo, sem truncar
        source: 'bg_onstart_fatal',
      );
    } catch (diagError) {
      print('[onStart] ❌ Erro ao salvar diagnóstico: $diagError');
    }
    
    // Enviar erro para UI via service
    try {
      service.invoke('error', {
        'title': 'BackgroundService Fatal Error',
        'message': errorMessage,
        'stack': stackTrace, // Stack completo
        'timestamp': DateTime.now().toIso8601String(), // Sempre gerar novo, nunca parse
        'source': 'bg_onstart_fatal',
      });
    } catch (invokeError) {
      print('[onStart] ❌ Erro ao enviar erro para UI: $invokeError');
    }
    
    try {
      service.stopSelf();
    } catch (_) {}
  }
}

/// Verifica se tem permissão de notificação antes de iniciar
Future<bool> checkNotificationPermission() async {
  return await _checkNotificationPermission();
}

/// Verifica todas as permissões necessárias antes de iniciar
Future<Map<String, bool>> _checkAllPermissions() async {
  final results = <String, bool>{};
  
  try {
    // Permissão de notificação (Android 13+)
    final notificationPerm = await _checkNotificationPermission();
    results['notification'] = notificationPerm;
    await AppLogger.info(AppLogger.tagPERM, 'notification=$notificationPerm', includeAndroidVersion: true);
    
    // Permissão de localização
    final locationPerm = await Geolocator.checkPermission();
    final hasLocation = locationPerm == LocationPermission.whileInUse || 
                        locationPerm == LocationPermission.always;
    results['location'] = hasLocation;
    await AppLogger.info(AppLogger.tagPERM, 'location=$hasLocation (${locationPerm.toString()})', includeAndroidVersion: true);
    
    // GPS ativo
    final gpsEnabled = await Geolocator.isLocationServiceEnabled();
    results['gps'] = gpsEnabled;
    await AppLogger.info(AppLogger.tagPERM, 'gps=$gpsEnabled', includeAndroidVersion: true);
    
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagPERM, 'Erro ao verificar permissões', e, stack);
  }
  
  return results;
}

/// Inicia o serviço de rastreamento
Future<bool> startLocationService() async {
  try {
    await AppLogger.info(AppLogger.tagSTART, '=== INICIANDO SERVIÇO ===', includeAndroidVersion: true);
    
    // Verificar todas as permissões
    final permissions = await _checkAllPermissions();
    
    // Verificar permissão de notificação PRIMEIRO (Android 13+)
    if (permissions['notification'] != true) {
      final errorMsg = 'Permissão de notificação negada - necessário para Foreground Service';
      await AppLogger.warning(AppLogger.tagPERM, errorMsg);
      await DiagnosticsStore.saveLastError(
        'Permissão Negada',
        errorMsg,
        'Permissão de notificação não concedida',
        source: 'start_service',
      );
      return false;
    }
    
    // Verificar permissão de localização
    if (permissions['location'] != true) {
      final errorMsg = 'Permissão de localização negada';
      await AppLogger.warning(AppLogger.tagPERM, errorMsg);
      await DiagnosticsStore.saveLastError(
        'Permissão Negada',
        errorMsg,
        'Permissão de localização não concedida',
        source: 'start_service',
      );
      return false;
    }
    
    // Verificar GPS
    if (permissions['gps'] != true) {
      final errorMsg = 'GPS desligado';
      await AppLogger.warning(AppLogger.tagPERM, errorMsg);
      await DiagnosticsStore.saveLastError(
        'GPS Desligado',
        errorMsg,
        'Serviço de localização do Android está desligado',
        source: 'start_service',
      );
      return false;
    }

    // Salvar flag
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tracking_enabled', true);
    AppLogger.success(AppLogger.tagLocationService, 'Flag tracking_enabled=true salva');
    
    // Iniciar monitoramento do serviço (para MIUI que pode matar o serviço)
    try {
      await _startServiceMonitor();
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao iniciar monitoramento: $e');
    }
    
    // Iniciar WorkManager para auto-recovery (especialmente MIUI)
    try {
      await _startTrackingWorker();
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao iniciar WorkManager: $e');
    }

    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();

    if (!isRunning) {
      // CHECKPOINT: Antes de startService
      await CheckpointStore.setCheckpoint('START: before startService');
      await AppLogger.info(AppLogger.tagLocationService, 'Iniciando serviço...');
      
      try {
        await service.startService();
        
        // CHECKPOINT: Após startService
        await CheckpointStore.setCheckpoint('START: after startService');
        
        // Aguardar confirmação
        await Future.delayed(const Duration(seconds: 2));
        
        // Verificar se iniciou
        for (int i = 0; i < 3; i++) {
          final checkRunning = await service.isRunning();
          if (checkRunning) {
            await CheckpointStore.setCheckpoint('START: service confirmed running');
            await AppLogger.success(AppLogger.tagLocationService, 'Serviço confirmado rodando (tentativa ${i + 1})');
            return true;
          }
          await Future.delayed(const Duration(seconds: 1));
        }
        
        await CheckpointStore.setCheckpoint('START: service not confirmed but continuing');
        await AppLogger.warning(AppLogger.tagLocationService, 'Serviço não confirmado, mas continuando...');
        return true;
      } catch (e, stack) {
        final errorMsg = e.toString();
        final stackTrace = stack.toString();
        
        await CheckpointStore.setCheckpoint('START: FAILED - startService: ${errorMsg.substring(0, errorMsg.length > 50 ? 50 : errorMsg.length)}');
        AppLogger.error(AppLogger.tagLocationService, 'ERRO ao iniciar serviço', e, stack);
        
        // Salvar erro completo no diagnóstico
        await DiagnosticsStore.saveLastError(
          'startLocationService failed',
          errorMsg,
          stackTrace, // Stack completo
          source: 'start_location_service',
        );
        
        return false;
      }
    } else {
      await CheckpointStore.setCheckpoint('START: service already running');
      await AppLogger.success(AppLogger.tagLocationService, 'Serviço já está rodando');
      return true;
    }
  } catch (e, stack) {
    final errorMsg = e.toString();
    final stackTrace = stack.toString();
    
    await CheckpointStore.setCheckpoint('START: FAILED - startLocationService exception');
    AppLogger.error(AppLogger.tagLocationService, 'Erro ao iniciar serviço', e, stack);
    
    // Salvar erro completo no diagnóstico
    await DiagnosticsStore.saveLastError(
      'startLocationService failed',
      errorMsg,
      stackTrace, // Stack completo
      source: 'start_location_service',
    );
    
    return false;
  }
}

/// Para o serviço de rastreamento
Future<void> stopLocationService() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tracking_enabled', false);
    AppLogger.success(AppLogger.tagLocationService, 'Flag tracking_enabled=false salva');
    
    // Parar monitoramento do serviço
    try {
      await _stopServiceMonitor();
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao parar monitoramento: $e');
    }
    
    // Parar WorkManager
    try {
      await _stopTrackingWorker();
    } catch (e) {
      AppLogger.warning(AppLogger.tagLocationService, 'Erro ao parar WorkManager: $e');
    }

    final service = FlutterBackgroundService();
    service.invoke('stopService');
    
    await flutterLocalNotificationsPlugin.cancel(notificationId);
    
    AppLogger.success(AppLogger.tagLocationService, 'Serviço parado');
  } catch (e, stack) {
    AppLogger.error(AppLogger.tagLocationService, 'Erro ao parar serviço', e, stack);
  }
}

/// Inicia monitoramento do serviço (para MIUI que pode matar o serviço)
Future<void> _startServiceMonitor() async {
  try {
    if (Platform.isAndroid) {
      const platform = MethodChannel('service_monitor');
      await platform.invokeMethod('startMonitoring');
      AppLogger.success(AppLogger.tagLocationService, 'Monitoramento do serviço iniciado');
    }
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao iniciar monitoramento: $e');
  }
}

/// Para monitoramento do serviço
Future<void> _stopServiceMonitor() async {
  try {
    if (Platform.isAndroid) {
      const platform = MethodChannel('service_monitor');
      await platform.invokeMethod('stopMonitoring');
      AppLogger.success(AppLogger.tagLocationService, 'Monitoramento do serviço parado');
    }
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao parar monitoramento: $e');
  }
}

/// Inicia WorkManager para auto-recovery
Future<void> _startTrackingWorker() async {
  try {
    if (Platform.isAndroid) {
      const platform = MethodChannel('tracking_worker');
      await platform.invokeMethod('start');
      AppLogger.success(AppLogger.tagLocationService, 'WorkManager iniciado');
    }
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao iniciar WorkManager: $e');
  }
}

/// Para WorkManager
Future<void> _stopTrackingWorker() async {
  try {
    if (Platform.isAndroid) {
      const platform = MethodChannel('tracking_worker');
      await platform.invokeMethod('stop');
      AppLogger.success(AppLogger.tagLocationService, 'WorkManager parado');
    }
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao parar WorkManager: $e');
  }
}

/// Verifica se o serviço está rodando
Future<bool> isLocationServiceRunning() async {
  try {
    final service = FlutterBackgroundService();
    return await service.isRunning();
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao verificar status: $e');
    return false;
  }
}

/// Obtém contador de pendências
Future<int> getPendingCount() async {
  try {
    return await OfflineQueue.countPending();
  } catch (e) {
    AppLogger.warning(AppLogger.tagLocationService, 'Erro ao contar pendências: $e');
    return 0;
  }
}
