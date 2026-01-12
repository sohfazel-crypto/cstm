import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../services/location_service.dart';
import '../services/native_location_service.dart';
import '../network/api_client.dart';
import '../system/battery_optimization.dart';
import '../device/device_info_helper.dart';
import '../system/device_vendor.dart';
import '../system/xiaomi_settings.dart';
import '../diagnostics/diagnostics_store.dart';
import '../diagnostics/checkpoint_store.dart';
import '../diagnostics/native_crash_reader.dart';
import '../utils/logger.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isTracking = false;
  double? _lastLatitude;
  double? _lastLongitude;
  double? _lastAccuracy;
  DateTime? _lastUpdateTime;
  int _pendingCount = 0;
  StreamSubscription? _serviceSubscription;
  Timer? _pendingTimer;
  Timer? _locationUpdateTimer; // Timer para ler localizações do serviço nativo
  bool? _isBatteryOptimized; // null = não verificado ainda
  String _batteryStatusMessage = 'Verificando...';
  Map<String, String>? _lastError; // Último erro crítico
  bool _showErrorDetails = false; // Se deve mostrar detalhes do erro
  Map<String, String>? _lastCheckpoint; // Último checkpoint
  String? _lastNativeCrash; // Último crash nativo Android
  bool _showNativeCrashDetails = false; // Se deve mostrar detalhes do crash nativo
  bool _showDiagnosticCard = false; // Se deve mostrar card de diagnóstico (padrão: false - oculto)
  String _appVersion = 'Carregando...'; // Versão do app
  bool _isXiaomi = false; // Se o dispositivo é Xiaomi/Redmi
  bool _autoStartOnBoot = true; // Iniciar automaticamente ao reiniciar celular

  @override
  void initState() {
    super.initState();
    _checkServiceStatus();
    _loadLastLocationOnStart(); // Carregar última localização ao iniciar
    _listenToServiceUpdates();
    _startPendingTimer();
    _startLocationUpdateTimer(); // Timer para ler localizações do serviço nativo
    _checkBatteryOptimization();
    _loadLastError();
    _loadLastCheckpoint();
    _loadLastNativeCrash();
    _loadDiagnosticCardVisibility();
    _loadAppVersion();
    _checkIfXiaomi();
    _checkTrackingStatus();
    _loadAutoStartOnBoot();
  }
  
  /// Carrega a última localização salva ao iniciar o app
  Future<void> _loadLastLocationOnStart() async {
    try {
      print('[HomeScreen] Carregando última localização ao iniciar...');
      final locationData = await NativeLocationService.getLastLocation();
      print('[HomeScreen] Dados recebidos: $locationData');
      
      if (locationData != null && mounted) {
        final lat = locationData['latitude'] as double?;
        final lng = locationData['longitude'] as double?;
        final accuracy = locationData['accuracy'] as double?;
        final timestampStr = locationData['timestamp_str'] as String?;
        
        print('[HomeScreen] Valores parseados: lat=$lat, lng=$lng, accuracy=$accuracy, timestampStr=$timestampStr');
        
        if (lat != null && lng != null && lat != 0.0 && lng != 0.0) {
          setState(() {
            _lastLatitude = lat;
            _lastLongitude = lng;
            _lastAccuracy = accuracy;
            if (timestampStr != null && timestampStr.isNotEmpty) {
              final parsedTime = DateTime.tryParse(timestampStr);
              if (parsedTime != null) {
                // Converter para horário local se estiver em UTC
                _lastUpdateTime = parsedTime.isUtc ? parsedTime.toLocal() : parsedTime;
              } else {
                // Tentar usar timestamp numérico (Unix timestamp é sempre UTC)
                final timestamp = locationData['timestamp'] as int?;
                if (timestamp != null) {
                  // Timestamp Unix é UTC, converter para local
                  _lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal();
                }
              }
            } else {
              // Tentar usar timestamp numérico (Unix timestamp é sempre UTC)
              final timestamp = locationData['timestamp'] as int?;
              if (timestamp != null) {
                // Timestamp Unix é UTC, converter para local
                _lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal();
              }
            }
          });
          print('[HomeScreen] ✅ Última localização carregada: Lat=$lat, Lng=$lng');
        } else {
          print('[HomeScreen] ⚠️ Coordenadas inválidas ou zero: lat=$lat, lng=$lng');
        }
      } else {
        print('[HomeScreen] ⚠️ Nenhuma localização encontrada ou widget não montado');
      }
    } catch (e, stack) {
      print('[HomeScreen] ❌ Erro ao carregar última localização: $e');
      print('[HomeScreen] Stack: $stack');
    }
  }
  
  /// Verifica se o dispositivo é Xiaomi
  Future<void> _checkIfXiaomi() async {
    try {
      final isXiaomi = await DeviceVendor.isXiaomi();
      if (mounted) {
        setState(() {
          _isXiaomi = isXiaomi;
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao verificar se é Xiaomi', e);
    }
  }
  
  /// Verifica o status do rastreamento ao iniciar
  Future<void> _checkTrackingStatus() async {
    try {
      final isRunning = await NativeLocationService.isTrackingRunning();
      if (mounted) {
        setState(() {
          _isTracking = isRunning;
        });
        
        if (isRunning) {
          _listenToServiceUpdates(); // Manter subscription para atualizar UI (se ainda usar flutter_background_service)
        }
      }
    } catch (e) {
      AppLogger.warning(AppLogger.tagUI, 'Erro ao verificar status do rastreamento', e);
    }
  }
  
  /// Carrega preferência de auto-start ao boot
  Future<void> _loadAutoStartOnBoot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final autoStart = prefs.getBool('auto_start_on_boot') ?? true; // Default: true
      if (mounted) {
        setState(() {
          _autoStartOnBoot = autoStart;
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao carregar auto-start', e);
    }
  }
  
  /// Salva preferência de auto-start ao boot
  Future<void> _saveAutoStartOnBoot(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_start_on_boot', value);
      // Também salvar no formato Flutter (com prefixo flutter.)
      await prefs.setBool('flutter.auto_start_on_boot', value);
      if (mounted) {
        setState(() {
          _autoStartOnBoot = value;
        });
      }
      _showSuccess(value ? 'Iniciar automaticamente ao ligar: ATIVADO' : 'Iniciar automaticamente ao ligar: DESATIVADO');
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao salvar auto-start', e);
      _showError('Erro ao salvar configuração');
    }
  }
  
  /// Carrega versão do app
  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao carregar versão do app', e);
      if (mounted) {
        setState(() {
          _appVersion = 'Erro ao carregar';
        });
      }
    }
  }
  
  /// Carrega preferência de visibilidade do card de diagnóstico
  Future<void> _loadDiagnosticCardVisibility() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Se não existe preferência salva, usa null para manter padrão (oculto)
      // Se existe, usa o valor salvo
      final savedValue = prefs.getBool('show_diagnostic_card');
      final showCard = savedValue ?? false; // Padrão: false (oculto)
      if (mounted) {
        setState(() {
          _showDiagnosticCard = showCard;
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao carregar visibilidade do card', e);
    }
  }
  
  /// Salva preferência de visibilidade do card de diagnóstico
  Future<void> _saveDiagnosticCardVisibility(bool show) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('show_diagnostic_card', show);
      if (mounted) {
        setState(() {
          _showDiagnosticCard = show;
        });
      }
      _showSuccess(show ? 'Card de diagnóstico exibido' : 'Card de diagnóstico ocultado');
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao salvar visibilidade do card', e);
    }
  }
  
  /// Carrega último erro salvo
  Future<void> _loadLastError() async {
    try {
      final error = await DiagnosticsStore.loadLastError();
      if (mounted) {
        setState(() {
          _lastError = error;
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao carregar último erro', e);
    }
  }
  
  /// Carrega último checkpoint
  Future<void> _loadLastCheckpoint() async {
    try {
      final checkpoint = await CheckpointStore.getCheckpoint();
      if (mounted) {
        setState(() {
          _lastCheckpoint = checkpoint;
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao carregar checkpoint', e);
    }
  }
  
  /// Carrega último crash nativo
  Future<void> _loadLastNativeCrash() async {
    try {
      final crash = await NativeCrashReader.getLastNativeCrash();
      if (mounted) {
        setState(() {
          _lastNativeCrash = crash;
        });
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao carregar crash nativo', e);
    }
  }
  
  /// Limpa último crash nativo
  Future<void> _clearLastNativeCrash() async {
    try {
      final success = await NativeCrashReader.clearLastNativeCrash();
      if (mounted) {
        setState(() {
          _lastNativeCrash = null;
          _showNativeCrashDetails = false;
        });
      }
      if (success) {
        _showSuccess('Crash nativo limpo');
      } else {
        _showError('Erro ao limpar crash nativo');
      }
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao limpar crash nativo', e);
      _showError('Erro ao limpar crash nativo: $e');
    }
  }
  
  /// Copia crash nativo para clipboard
  void _copyNativeCrash() {
    if (_lastNativeCrash != null) {
      Clipboard.setData(ClipboardData(text: _lastNativeCrash!));
      _showSuccess('Crash nativo copiado para clipboard');
    }
  }
  
  /// Limpa checkpoint
  Future<void> _clearCheckpoint() async {
    try {
      await CheckpointStore.clearCheckpoint();
      if (mounted) {
        setState(() {
          _lastCheckpoint = null;
        });
      }
      _showSuccess('Checkpoint limpo');
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao limpar checkpoint', e);
      _showError('Erro ao limpar checkpoint: $e');
    }
  }
  
  /// Limpa último erro
  Future<void> _clearLastError() async {
    try {
      await DiagnosticsStore.clearLastError();
      if (mounted) {
        setState(() {
          _lastError = null;
          _showErrorDetails = false;
        });
      }
      _showSuccess('Erro limpo');
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao limpar último erro', e);
      _showError('Erro ao limpar: $e');
    }
  }
  
  /// Copia stack trace para clipboard
  void _copyStackTrace() {
    if (_lastError?['stack'] != null) {
      Clipboard.setData(ClipboardData(text: _lastError!['stack']!));
      _showSuccess('Stack trace copiado para clipboard');
    }
  }
  
  /// Copia diagnóstico completo para clipboard
  Future<void> _copyFullDiagnostic() async {
    try {
      final diagnostic = await DiagnosticsStore.generateDiagnosticReport();
      await Clipboard.setData(ClipboardData(text: diagnostic));
      _showSuccess('Diagnóstico completo copiado para clipboard');
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao copiar diagnóstico', e);
      _showError('Erro ao copiar diagnóstico: $e');
    }
  }

  /// Verifica status de otimização de bateria
  Future<void> _checkBatteryOptimization() async {
    try {
      final isIgnoring = await BatteryOptimization.isIgnoringBatteryOptimizations();
      final message = await BatteryOptimization.getStatusMessage();
      
      setState(() {
        _isBatteryOptimized = !isIgnoring; // true = otimizado (ruim), false = não otimizado (bom)
        _batteryStatusMessage = message;
      });
    } catch (e) {
      print('[HomeScreen] Erro ao verificar otimização de bateria: $e');
      setState(() {
        _batteryStatusMessage = 'Erro ao verificar';
      });
    }
  }

  /// Abre configurações de otimização de bateria
  Future<void> _openBatteryOptimizationSettings() async {
    try {
      await BatteryOptimization.requestIgnoreBatteryOptimizations();
      
      // Aguardar um pouco e revalidar status quando voltar
      Future.delayed(const Duration(seconds: 2), () {
        _checkBatteryOptimization();
      });
    } catch (e) {
      // Mostrar mensagem mais amigável com instruções
      final errorMsg = e.toString();
      if (errorMsg.contains('Não foi possível abrir')) {
        // Verificar se é Xiaomi/Redmi para dar instruções específicas
        try {
          final deviceInfo = DeviceInfoPlugin();
          final androidInfo = await deviceInfo.androidInfo;
          final manufacturer = androidInfo.manufacturer?.toLowerCase() ?? '';
          final brand = androidInfo.brand?.toLowerCase() ?? '';
          
          String instructions = 'Por favor, vá manualmente em:\n';
          if (manufacturer.contains('xiaomi') || brand.contains('xiaomi') || 
              manufacturer.contains('redmi') || brand.contains('redmi')) {
            instructions += 'Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições\n\n';
            instructions += 'OU\n\n';
            instructions += 'Configurações → Bateria → Otimização de bateria → Tracker Consultomaq → Sem restrições\n\n';
            instructions += 'No MIUI, também pode ser:\n';
            instructions += 'Configurações → Apps → Gerenciar apps → Tracker Consultomaq → Bateria → Sem restrições';
          } else {
            instructions += 'Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições';
          }
          
          _showError(
            'Não foi possível abrir as configurações automaticamente.\n\n'
            '$instructions\n\n'
            'Isso é essencial para o rastreamento funcionar em segundo plano.'
          );
        } catch (e2) {
          _showError(
            'Não foi possível abrir as configurações automaticamente.\n\n'
            'Por favor, vá manualmente em:\n'
            'Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições\n\n'
            'Isso é essencial para o rastreamento funcionar em segundo plano.'
          );
        }
      } else {
        _showError('Erro ao abrir configurações de otimização de bateria: $e');
      }
    }
  }

  @override
  void dispose() {
    _serviceSubscription?.cancel();
    _pendingTimer?.cancel();
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  /// Verifica o status atual do serviço
  Future<void> _checkServiceStatus() async {
    try {
      final isRunning = await NativeLocationService.isTrackingRunning();
      setState(() {
        _isTracking = isRunning;
      });
      
      // Se tracking está ativo, tentar carregar última localização imediatamente
      if (isRunning) {
        _forceLoadLastLocation();
      }
    } catch (e) {
      print('[HomeScreen] Erro ao verificar status: $e');
    }
  }
  
  /// Força o carregamento da última localização
  Future<void> _forceLoadLastLocation() async {
    try {
      print('[HomeScreen] 🔄 Forçando carregamento da última localização...');
      final locationData = await NativeLocationService.getLastLocation();
      if (locationData != null && mounted) {
        final lat = locationData['latitude'] as double?;
        final lng = locationData['longitude'] as double?;
        final accuracy = locationData['accuracy'] as double?;
        final timestampStr = locationData['timestamp_str'] as String?;
        
        if (lat != null && lng != null && lat != 0.0 && lng != 0.0) {
          setState(() {
            _lastLatitude = lat;
            _lastLongitude = lng;
            _lastAccuracy = accuracy;
            if (timestampStr != null && timestampStr.isNotEmpty) {
              final parsedTime = DateTime.tryParse(timestampStr);
              if (parsedTime != null) {
                // Converter para horário local se estiver em UTC
                _lastUpdateTime = parsedTime.isUtc ? parsedTime.toLocal() : parsedTime;
              } else {
                final timestamp = locationData['timestamp'] as int?;
                if (timestamp != null) {
                  // Timestamp Unix é UTC, converter para local
                  _lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal();
                }
              }
            } else {
              final timestamp = locationData['timestamp'] as int?;
              if (timestamp != null) {
                // Timestamp Unix é UTC, converter para local
                _lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal();
              }
            }
          });
          print('[HomeScreen] ✅ Última localização forçada: Lat=$lat, Lng=$lng');
        }
      }
    } catch (e) {
      print('[HomeScreen] ❌ Erro ao forçar carregamento: $e');
    }
  }

  /// Escuta atualizações do serviço
  void _listenToServiceUpdates() {
    try {
      final service = FlutterBackgroundService();
      _serviceSubscription = service.on('updateLocation').listen((event) {
        if (event != null) {
          setState(() {
            _lastLatitude = event['latitude'] as double?;
            _lastLongitude = event['longitude'] as double?;
            _lastAccuracy = event['accuracy'] as double?;
            _pendingCount = event['pendingCount'] as int? ?? 0;
            final timestampStr = event['timestamp'] as String?;
            if (timestampStr != null && timestampStr != 'Unknown') {
              final parsedTime = DateTime.tryParse(timestampStr);
              if (parsedTime != null) {
                // Converter para horário local se estiver em UTC
                _lastUpdateTime = parsedTime.isUtc ? parsedTime.toLocal() : parsedTime;
              }
            }
          });
        }
      });
      
      // Escutar erros do background service
      service.on('error').listen((event) {
        if (event != null && mounted) {
          setState(() {
            _lastError = {
              'title': event['title'] as String? ?? 'Erro desconhecido',
              'message': event['message'] as String? ?? 'Sem mensagem',
              'stack': event['stack'] as String? ?? 'Sem stack trace',
              'timestamp': event['timestamp'] as String? ?? DateTime.now().toIso8601String(),
              'source': event['source'] as String? ?? 'unknown',
            };
            _showErrorDetails = true; // Mostrar detalhes automaticamente
          });
          _showError('Erro crítico detectado! Veja Diagnóstico abaixo.');
        }
      });
    } catch (e) {
      AppLogger.error(AppLogger.tagUI, 'Erro ao escutar atualizações', e);
    }
  }

  /// Timer para atualizar contador de pendências
  void _startPendingTimer() {
    _pendingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_isTracking) {
        try {
          final count = await getPendingCount();
          if (mounted) {
            setState(() {
              _pendingCount = count;
            });
          }
        } catch (e) {
          print('[HomeScreen] Erro ao atualizar pendências: $e');
        }
      }
    });
  }
  
  /// Timer para ler atualizações de localização do serviço nativo
  void _startLocationUpdateTimer() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      try {
        // Sempre tentar carregar última localização quando tracking está ativo
        // ou quando não temos última localização carregada ainda
        if (_isTracking || _lastLatitude == null) {
          final locationData = await NativeLocationService.getLastLocation();
          if (locationData != null && mounted) {
            final lat = locationData['latitude'] as double?;
            final lng = locationData['longitude'] as double?;
            final accuracy = locationData['accuracy'] as double?;
            final timestampStr = locationData['timestamp_str'] as String?;
            
            if (lat != null && lng != null && lat != 0.0 && lng != 0.0) {
              // Verificar se os valores mudaram antes de fazer setState
              final shouldUpdate = _lastLatitude != lat || _lastLongitude != lng;
              
              if (shouldUpdate || _lastLatitude == null) {
                setState(() {
                  _lastLatitude = lat;
                  _lastLongitude = lng;
                  _lastAccuracy = accuracy;
                  if (timestampStr != null && timestampStr.isNotEmpty) {
                    final parsedTime = DateTime.tryParse(timestampStr);
                    if (parsedTime != null) {
                      // Converter para horário local se estiver em UTC
                      _lastUpdateTime = parsedTime.isUtc ? parsedTime.toLocal() : parsedTime;
                    } else {
                      // Tentar usar timestamp numérico (Unix timestamp é sempre UTC)
                      final timestamp = locationData['timestamp'] as int?;
                      if (timestamp != null) {
                        // Timestamp Unix é UTC, converter para local
                        _lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal();
                      }
                    }
                  } else {
                    // Tentar usar timestamp numérico (Unix timestamp é sempre UTC)
                    final timestamp = locationData['timestamp'] as int?;
                    if (timestamp != null) {
                      // Timestamp Unix é UTC, converter para local
                      _lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toLocal();
                    }
                  }
                });
                print('[HomeScreen] ✅ Timer atualizou última localização: Lat=$lat, Lng=$lng');
              }
            }
          } else if (mounted && _isTracking) {
            // Se tracking está ativo mas não há dados, tentar novamente
            print('[HomeScreen] ⚠️ Tracking ativo mas nenhuma localização encontrada ainda');
          }
        }
      } catch (e) {
        print('[HomeScreen] ❌ Erro no timer de localização: $e');
      }
    });
  }

  /// Solicita permissões de localização em ordem
  /// IMPORTANTE: NÃO abre Settings automaticamente - apenas solicita permissões
  Future<bool> _requestLocationPermissions() async {
    await AppLogger.info(AppLogger.tagPERM, 'Solicitando permissões de localização...', includeAndroidVersion: true);

    // 1. Verificar e solicitar permissão básica
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        await AppLogger.warning(AppLogger.tagPERM, 'Permissão de localização negada');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      await AppLogger.warning(AppLogger.tagPERM, 'Permissão de localização negada permanentemente');
      return false;
    }

    // 2. Se está "whileInUse", tentar solicitar "always" (background)
    // NÃO abrir Settings automaticamente - apenas tentar solicitar
    if (permission == LocationPermission.whileInUse) {
      await AppLogger.info(AppLogger.tagPERM, 'Tentando solicitar permissão de localização em segundo plano...');
      
      // Tentar solicitar "always" via geolocator
      permission = await Geolocator.requestPermission();
      
      // Também tentar via permission_handler (sem abrir Settings)
      try {
        var status = await Permission.locationAlways.request();
        if (status.isDenied || status.isPermanentlyDenied) {
          await AppLogger.warning(AppLogger.tagPERM, 'Permissão de segundo plano negada - usuário precisa permitir manualmente');
          // Não abrir Settings - apenas avisar
        } else {
          await AppLogger.success(AppLogger.tagPERM, 'Permissão de segundo plano concedida');
        }
      } catch (e) {
        await AppLogger.warning(AppLogger.tagPERM, 'Erro ao solicitar permissão de segundo plano', e);
      }
    }

    // 3. Solicitar permissão de notificações (Android 13+) - já feito antes, apenas logar
    try {
      var notificationStatus = await Permission.notification.status;
      if (notificationStatus.isDenied) {
        await AppLogger.warning(AppLogger.tagPERM, 'Permissão de notificação negada');
      } else {
        await AppLogger.success(AppLogger.tagPERM, 'Permissão de notificação OK');
      }
    } catch (e) {
      await AppLogger.warning(AppLogger.tagPERM, 'Erro ao verificar permissão de notificação', e);
    }

    // 4. Verificar otimização de bateria (NÃO solicitar automaticamente)
    // A solicitação será feita apenas se usuário clicar em botão específico
    try {
      final currentStatus = await Permission.ignoreBatteryOptimizations.status;
      if (currentStatus.isGranted) {
        await AppLogger.success(AppLogger.tagPERM, 'Otimização de bateria já está desativada');
      } else {
        await AppLogger.warning(AppLogger.tagPERM, 'Otimização de bateria ativa - usuário precisa desativar manualmente');
        // NÃO abrir Settings automaticamente - apenas avisar
      }
    } catch (e) {
      await AppLogger.warning(AppLogger.tagPERM, 'Erro ao verificar otimização de bateria', e);
    }

    return true;
  }

  /// Inicia o rastreamento
  Future<void> _startTracking() async {
    await AppLogger.info(AppLogger.tagSTART, '=== INICIANDO RASTREAMENTO ===', includeAndroidVersion: true);
    await CheckpointStore.setCheckpoint('START: clicked');

    try {
      // CHECKPOINT: Verificando permissão de notificação
      await CheckpointStore.setCheckpoint('START: checking notification permission');
      await AppLogger.info(AppLogger.tagSTART, 'Verificando permissão de notificação...');
      
      // 1. Verificar permissão de notificação PRIMEIRO (Android 13+)
      // Sem notificação, o Foreground Service não pode iniciar no Android 16
      final hasNotificationPermission = await checkNotificationPermission();
      if (!hasNotificationPermission) {
        await CheckpointStore.setCheckpoint('START: FAILED - notification permission denied');
        await DiagnosticsStore.saveLastError(
          'Permissão Negada',
          'Permissão de notificação negada - necessário para Foreground Service',
          'Usuário negou permissão de notificação',
          source: 'start_tracking',
        );
        
        // NÃO abrir Settings automaticamente - mostrar aviso com botão
        final shouldOpenSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ Permissão de Notificação Necessária'),
            content: const Text(
              'O app precisa de permissão de notificação para funcionar em segundo plano.\n\n'
              'Sem essa permissão, o rastreamento não pode ser iniciado.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Abrir Configurações'),
              ),
            ],
          ),
        );

        if (shouldOpenSettings == true) {
          // Usuário clicou em "Abrir Configurações" - abrir agora
          await openAppSettings();
        }
        return;
      }
      await CheckpointStore.setCheckpoint('START: notification permission OK');

      // CHECKPOINT: Verificando permissões de localização
      await CheckpointStore.setCheckpoint('START: checking location permission');
      await AppLogger.info(AppLogger.tagSTART, 'Verificando permissões de localização...');
      
      // 2. Solicitar permissões de localização (SEM abrir Settings automaticamente)
      final hasPermission = await _requestLocationPermissions();
      if (!hasPermission) {
        await CheckpointStore.setCheckpoint('START: FAILED - location permission denied');
        await DiagnosticsStore.saveLastError(
          'Permissão Negada',
          'Permissão de localização negada',
          'Usuário negou permissão de localização',
          source: 'start_tracking',
        );
        
        // NÃO abrir Settings automaticamente - mostrar aviso com botão
        final shouldOpenSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ Permissão de Localização Necessária'),
            content: const Text(
              'O app precisa de permissão de localização para funcionar.\n\n'
              'Sem essa permissão, o rastreamento não pode ser iniciado.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Abrir Configurações'),
              ),
            ],
          ),
        );

        if (shouldOpenSettings == true) {
          await openAppSettings();
        }
        return;
      }
      await CheckpointStore.setCheckpoint('START: location permission OK');

      // CHECKPOINT: Verificando GPS
      await CheckpointStore.setCheckpoint('START: checking GPS');
      await AppLogger.info(AppLogger.tagSTART, 'Verificando GPS...');
      
      // 3. Verificar se GPS está ativo
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await CheckpointStore.setCheckpoint('START: FAILED - GPS disabled');
        await DiagnosticsStore.saveLastError(
          'GPS Desligado',
          'GPS desligado',
          'Serviço de localização do Android está desligado',
          source: 'start_tracking',
        );
        
        // NÃO abrir Settings automaticamente - mostrar aviso com botão
        final shouldOpenSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ GPS Desligado'),
            content: const Text(
              'O GPS precisa estar ativado para o rastreamento funcionar.\n\n'
              'Por favor, ative o GPS nas configurações.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Abrir Configurações'),
              ),
            ],
          ),
        );

        if (shouldOpenSettings == true) {
          await Geolocator.openLocationSettings();
        }
        return;
      }
      await CheckpointStore.setCheckpoint('START: GPS OK');

      // CHECKPOINT: Verificando otimização de bateria
      await CheckpointStore.setCheckpoint('START: checking battery optimization');
      await AppLogger.info(AppLogger.tagSTART, 'Verificando otimização de bateria...');
      
      // 4. Verificar otimização de bateria (NÃO abrir Settings automaticamente)
      final isIgnoring = await BatteryOptimization.isIgnoringBatteryOptimizations();
      if (!isIgnoring) {
        // Mostrar modal recomendando desativar, mas permitir iniciar mesmo assim
        final shouldContinue = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ Otimização de Bateria Ativa'),
            content: const Text(
              'A otimização de bateria está ativa. Isso pode fazer o sistema encerrar o rastreamento em segundo plano.\n\n'
              'Recomendamos desativar a otimização de bateria para garantir que o rastreamento continue funcionando.\n\n'
              'Deseja continuar mesmo assim?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Continuar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop(false);
                  // Usuário clicou em "Desativar Otimização" - abrir Settings
                  await BatteryOptimization.requestIgnoreBatteryOptimizations();
                  // Revalidar após voltar
                  Future.delayed(const Duration(seconds: 2), () {
                    _checkBatteryOptimization();
                  });
                },
                child: const Text('Desativar Otimização'),
              ),
            ],
          ),
        );

        if (shouldContinue != true) {
          await CheckpointStore.setCheckpoint('START: cancelled - battery optimization');
          return; // Usuário cancelou ou foi para configurações
        }
      }
      await CheckpointStore.setCheckpoint('START: battery optimization OK');

      // CHECKPOINT: Iniciando serviço nativo
      await CheckpointStore.setCheckpoint('START: starting native service');
      await AppLogger.info(AppLogger.tagSTART, 'Iniciando serviço nativo de rastreamento...');
      
      // 5. Iniciar serviço nativo (Kotlin - mais robusto)
      try {
        // Obter device ID e model
        final prefs = await SharedPreferences.getInstance();
        
        // Salvar tracking_enabled=true ANTES de iniciar
        await prefs.setBool('tracking_enabled', true);
        await prefs.setBool('flutter.tracking_enabled', true);
        
        String deviceId = prefs.getString('device_id') ?? '';
        if (deviceId.isEmpty) {
          deviceId = '${DateTime.now().millisecondsSinceEpoch}_${(1000 + (9999 - 1000) * (DateTime.now().microsecond / 1000000)).round()}';
          await prefs.setString('device_id', deviceId);
        }
        
        final deviceModel = await DeviceInfoHelper.getDeviceModelName();
        
        // URL da API
        const apiUrl = 'https://intranet.consultomaq.net/api/location/log';
        
        // Iniciar serviço nativo
        final started = await NativeLocationService.startTracking(
          apiUrl: apiUrl,
          deviceId: deviceId,
          deviceModel: deviceModel,
          intervalSeconds: 600, // 10 minutos
        );
        if (!started) {
          await CheckpointStore.setCheckpoint('START: FAILED - native service start returned false');
          await DiagnosticsStore.saveLastError(
            'NativeLocationService.startTracking failed',
            'NativeLocationService.startTracking() retornou false',
            'Serviço nativo não iniciou corretamente',
            source: 'start_tracking_native',
          );
          _showError(
            'Erro ao iniciar serviço de rastreamento.\n\n'
            'O serviço foi inicializado mas não conseguiu iniciar.\n\n'
            'Verifique o Diagnóstico para mais detalhes.',
          );
          await _loadLastError();
          return;
        }
        await CheckpointStore.setCheckpoint('START: native service started');
        await AppLogger.success(AppLogger.tagSTART, '✅ Serviço nativo iniciado com sucesso');
      } catch (e, stack) {
        // ERRO REAL ao iniciar serviço
        final errorMessage = e.toString();
        final stackTrace = stack.toString();
        
        print('[START] ❌ ERRO ao iniciar serviço: $errorMessage');
        print('[START] Stack completo:');
        print(stackTrace);
        
        await CheckpointStore.setCheckpoint('START: FAILED - NativeLocationService exception');
        await DiagnosticsStore.saveLastError(
          'NativeLocationService.startTracking failed',
          errorMessage, // Erro REAL
          stackTrace, // Stack REAL completo
          source: 'start_tracking_native',
        );
        
        // Mostrar erro REAL na UI
        if (mounted) {
          _showError(
            'Erro ao iniciar serviço:\n\n'
            '$errorMessage\n\n'
            'Verifique o Diagnóstico para mais detalhes.',
          );
          await _loadLastError();
        }
        return;
      }

      // CHECKPOINT: Subscribindo a eventos
      await CheckpointStore.setCheckpoint('START: subscribing to service events');
      await AppLogger.info(AppLogger.tagSTART, 'Subscrevendo a eventos do serviço...');

      setState(() {
        _isTracking = true;
      });

      // CHECKPOINT: Sucesso
      await CheckpointStore.setCheckpoint('START: SUCCESS - tracking started');
      await AppLogger.success(AppLogger.tagSTART, '✅ Rastreamento iniciado com sucesso!');
      
      // Forçar carregamento da última localização após iniciar tracking
      await _forceLoadLastLocation();
      
      _showSuccess('✅ Rastreamento iniciado!\nNotificação persistente ativa.\nFunciona mesmo com app fechado.');
      
      // Recarregar checkpoint para atualizar UI
      await _loadLastCheckpoint();
    } catch (e, stack) {
      // ERRO REAL - capturar completo
      final errorMessage = e.toString();
      final stackTrace = stack.toString();
      
      print('[START] ❌ ERRO GERAL ao iniciar rastreamento: $errorMessage');
      print('[START] Stack completo:');
      print(stackTrace);
      
      await CheckpointStore.setCheckpoint('START: FAILED - general exception');
      AppLogger.error(AppLogger.tagCRASH, 'Erro ao iniciar rastreamento', e, stack);
      await DiagnosticsStore.saveLastError(
        'Erro ao Iniciar Rastreamento',
        errorMessage, // Erro REAL completo
        stackTrace, // Stack REAL completo
        source: 'start_tracking',
      );
      
      // Mostrar erro REAL na UI
      if (mounted) {
        _showError(
          'Erro ao iniciar rastreamento:\n\n'
          '$errorMessage\n\n'
          'Verifique o Diagnóstico para mais detalhes.',
        );
        setState(() {
          _isTracking = false;
        });
        
        // Recarregar checkpoint e erro para atualizar UI
        await _loadLastCheckpoint();
        await _loadLastError();
      }
    }
  }

  /// Para o rastreamento
  Future<void> _stopTracking() async {
    print('[HomeScreen] === PARANDO RASTREAMENTO ===');

    try {
      // Salvar tracking_enabled=false ANTES de parar
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tracking_enabled', false);
      await prefs.setBool('flutter.tracking_enabled', false);
      
      // Parar serviço nativo
      final stopped = await NativeLocationService.stopTracking();
      
      if (!stopped) {
        _showError('Erro ao parar serviço nativo');
        return;
      }
      
      setState(() {
        _isTracking = false;
        _lastLatitude = null;
        _lastLongitude = null;
        _lastAccuracy = null;
        _lastUpdateTime = null;
      });

      _showSuccess('Rastreamento parado');
    } catch (e) {
      print('[HomeScreen] Erro ao parar: $e');
      _showError('Erro ao parar rastreamento');
      setState(() {
        _isTracking = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showWarning(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String? _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return null;
    try {
      // Converter para horário local se estiver em UTC
      final localTime = dateTime.isUtc ? dateTime.toLocal() : dateTime;
      return '${localTime.day}/${localTime.month}/${localTime.year} ${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}:${localTime.second.toString().padLeft(2, '0')}';
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/icon/logo_consultomaq_completa.png',
              width: 32,
              height: 32,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 12),
            const Text('Tracker Consultomaq'),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // Botão para mostrar/ocultar card de diagnóstico
          IconButton(
            icon: Icon(_showDiagnosticCard ? Icons.visibility : Icons.visibility_off),
            tooltip: _showDiagnosticCard ? 'Ocultar Diagnóstico' : 'Mostrar Diagnóstico',
            onPressed: () {
              _saveDiagnosticCardVisibility(!_showDiagnosticCard);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card - Melhorado
            Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: _isTracking 
                        ? [Colors.green.shade50, Colors.green.shade100]
                        : [Colors.grey.shade50, Colors.grey.shade100],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (_isTracking ? Colors.green : Colors.grey).withOpacity(0.3),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isTracking ? Icons.location_on : Icons.location_off,
                        size: 64,
                        color: _isTracking ? Colors.green.shade700 : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _isTracking ? 'Rastreamento Ativo' : 'Rastreamento Parado',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _isTracking ? Colors.green.shade800 : Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isTracking ? 'Localização sendo capturada' : 'Aguardando início',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Otimização de Bateria Card - Melhorado
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: _isBatteryOptimized == true 
                  ? Colors.orange[50] 
                  : (_isBatteryOptimized == false ? Colors.green[50] : Colors.grey[50]),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isBatteryOptimized == true 
                              ? Icons.battery_alert 
                              : (_isBatteryOptimized == false ? Icons.battery_charging_full : Icons.battery_unknown),
                          color: _isBatteryOptimized == true 
                              ? Colors.orange[800] 
                              : (_isBatteryOptimized == false ? Colors.green[800] : Colors.grey),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Otimização de Bateria',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      'Status',
                      _batteryStatusMessage,
                      valueColor: _isBatteryOptimized == true 
                          ? Colors.orange[800] 
                          : (_isBatteryOptimized == false ? Colors.green[800] : Colors.grey),
                    ),
                    if (_isBatteryOptimized == true) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _openBatteryOptimizationSettings,
                          icon: const Icon(Icons.settings),
                          label: const Text(
                            'Permitir execução em segundo plano (não otimizar bateria)',
                            style: TextStyle(fontSize: 14),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Card de Configurações Xiaomi (apenas para dispositivos Xiaomi/Redmi)
            if (_isXiaomi) ...[
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                color: Colors.red[50],
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.phone_android,
                            color: Colors.red[800],
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              '⚙️ Configurações Xiaomi (Obrigatório)',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange[300]!),
                        ),
                        child: const Text(
                          '⚠️ IMPORTANTE: No Xiaomi/Redmi, você DEVE configurar estas opções para o rastreamento funcionar corretamente, especialmente ao fechar todos os apps.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Status atual
                      _buildInfoRow(
                        'Otimização de Bateria',
                        _batteryStatusMessage,
                        valueColor: _isBatteryOptimized == true 
                            ? Colors.orange[800] 
                            : (_isBatteryOptimized == false ? Colors.green[800] : Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      // Botões de configuração
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final opened = await XiaomiSettings.openAutostartSettings();
                            if (!opened) {
                              _showError('Não foi possível abrir configurações de Autostart. Vá manualmente em: Configurações → Apps → Tracker Consultomaq → Autostart');
                            } else {
                              _showSuccess('Configure o Autostart para "Permitir"');
                            }
                          },
                          icon: const Icon(Icons.power_settings_new),
                          label: const Text('1. Ativar Autostart'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final opened = await XiaomiSettings.openBatterySaverSettings();
                            if (!opened) {
                              _openBatteryOptimizationSettings();
                            } else {
                              _showSuccess('Configure a Bateria para "Sem restrições"');
                            }
                          },
                          icon: const Icon(Icons.battery_charging_full),
                          label: const Text('2. Bateria: Sem Restrições'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final opened = await XiaomiSettings.openBackgroundActivitySettings();
                            if (!opened) {
                              await XiaomiSettings.openAppDetailsSettings();
                            }
                            _showSuccess('Configure "Permitir atividade em segundo plano"');
                          },
                          icon: const Icon(Icons.settings_backup_restore),
                          label: const Text('3. Permitir Atividade em Segundo Plano'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await XiaomiSettings.openAppDetailsSettings();
                            _showSuccess('Nas configurações do app, verifique todas as permissões');
                          },
                          icon: const Icon(Icons.settings),
                          label: const Text('Abrir Todas as Configurações do App'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey[800],
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      // Checklist manual
                      const Text(
                        '📋 Checklist Manual:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildChecklistItem('Fixar o app na tela de recentes (ícone de cadeado)'),
                      _buildChecklistItem('NÃO use "Limpar tudo" ou "Boosters"'),
                      _buildChecklistItem('Permitir execução em segundo plano'),
                      _buildChecklistItem('Manter notificações ativas'),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'ℹ️ Mesmo com todas as configurações, se você usar "Limpar todos os apps", o MIUI pode matar o processo. O app tentará reiniciar automaticamente em até 15 minutos.',
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Card de Crash Nativo Android (aparece se houver crash nativo) - Melhorado
            if (_lastNativeCrash != null) ...[
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                color: Colors.red[50],
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.bug_report,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              '⚠️ Último Crash Nativo (Android)',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(_showNativeCrashDetails ? Icons.expand_less : Icons.expand_more),
                            onPressed: () {
                              setState(() {
                                _showNativeCrashDetails = !_showNativeCrashDetails;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_showNativeCrashDetails) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          constraints: const BoxConstraints(maxHeight: 400),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              _lastNativeCrash!,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _copyNativeCrash,
                              icon: const Icon(Icons.content_copy, size: 16),
                              label: const Text('Copiar'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _clearLastNativeCrash,
                              icon: const Icon(Icons.clear, size: 16),
                              label: const Text('Limpar'),
                            ),
                          ],
                        ),
                      ] else ...[
                        const Text(
                          'Crash nativo capturado. Clique em "Ver Detalhes" para ver o stack trace completo.',
                          style: TextStyle(fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _showNativeCrashDetails = true;
                                });
                              },
                              child: const Text('Ver Detalhes'),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _clearLastNativeCrash,
                              child: const Text('Limpar'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Card de Diagnóstico (aparece se houver erro OU checkpoint E se estiver habilitado) - Melhorado
            if ((_lastError != null || _lastCheckpoint != null) && _showDiagnosticCard) ...[
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: (_lastError != null) 
                          ? [Colors.red.shade50, Colors.red.shade100]
                          : [Colors.orange.shade50, Colors.orange.shade100],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header melhorado
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: ((_lastError != null) ? Colors.red : Colors.orange).withOpacity(0.2),
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Icon(
                              _lastError != null ? Icons.bug_report : Icons.flag,
                              color: _lastError != null ? Colors.red.shade700 : Colors.orange.shade700,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              '🔍 Diagnóstico',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _showErrorDetails ? Icons.expand_less : Icons.expand_more,
                              size: 28,
                            ),
                            onPressed: () {
                              setState(() {
                                _showErrorDetails = !_showErrorDetails;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Último Checkpoint (sempre mostrar se existir) - Melhorado
                      if (_lastCheckpoint != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.orange.shade200,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.flag, size: 18, color: Colors.orange.shade700),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Checkpoint',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildInfoRow(
                                'Último Checkpoint',
                                _lastCheckpoint!['value'] ?? 'Unknown',
                                valueColor: Colors.orange[800],
                              ),
                              _buildInfoRow(
                                'Timestamp',
                                _lastCheckpoint!['timestamp'] != null && _lastCheckpoint!['timestamp'] != 'Unknown'
                                    ? (_formatDateTime(DateTime.tryParse(_lastCheckpoint!['timestamp']!)) ?? _lastCheckpoint!['timestamp']!)
                                    : (_lastCheckpoint!['timestamp'] ?? 'Unknown'),
                              ),
                              _buildInfoRow(
                                'Android',
                                _lastCheckpoint!['androidSdk'] ?? 'Unknown',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _clearCheckpoint,
                              icon: const Icon(Icons.clear, size: 16),
                              label: const Text('Limpar Checkpoint'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange.shade700,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            if (_lastError != null) const Spacer(),
                          ],
                        ),
                        if (_lastError != null) ...[
                          const SizedBox(height: 16),
                          Divider(color: Colors.red.shade200, thickness: 1),
                          const SizedBox(height: 16),
                        ],
                      ],
                      
                      // Último Erro (se existir) - Melhorado
                      if (_lastError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red.shade200,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.error_outline, size: 18, color: Colors.red.shade700),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Último Erro Crítico',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildInfoRow(
                                'Título',
                                _lastError!['title'] ?? 'Erro desconhecido',
                                valueColor: Colors.red[800],
                              ),
                              _buildInfoRow(
                                'Mensagem',
                                _lastError!['message'] ?? 'Sem mensagem',
                                valueColor: Colors.red[800],
                              ),
                              _buildInfoRow(
                                'Origem',
                                _lastError!['source'] ?? 'unknown',
                              ),
                              _buildInfoRow(
                                'Android',
                                _lastError!['androidVersion'] ?? 'Unknown',
                              ),
                              _buildInfoRow(
                                'Device Model',
                                _lastError!['deviceModel'] ?? 'Unknown',
                              ),
                              _buildInfoRow(
                                'Checkpoint',
                                _lastError!['checkpoint'] ?? 'Unknown',
                              ),
                              _buildInfoRow(
                                'Timestamp',
                                _lastError!['timestamp'] != null && _lastError!['timestamp'] != 'Unknown'
                                    ? (_formatDateTime(DateTime.tryParse(_lastError!['timestamp']!)) ?? _lastError!['timestamp']!)
                                    : (_lastError!['timestamp'] ?? 'Unknown'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_showErrorDetails && _lastError != null) ...[
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 12),
                        const Text(
                          'Stack Trace:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          constraints: const BoxConstraints(maxHeight: 400), // Aumentado para mostrar stack completo
                          child: SingleChildScrollView(
                            child: SelectableText(
                              _lastError!['stack'] ?? 'Sem stack trace',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _copyFullDiagnostic,
                              icon: const Icon(Icons.content_copy, size: 16),
                              label: const Text('Copiar Diagnóstico Completo'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _copyStackTrace,
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Copiar Stack'),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _clearLastError,
                              icon: const Icon(Icons.clear, size: 16),
                              label: const Text('Limpar Erro'),
                            ),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _showErrorDetails = true;
                                });
                              },
                              child: const Text('Ver Detalhes'),
                            ),
                            const Spacer(),
                            if (_lastCheckpoint != null)
                              TextButton(
                                onPressed: _clearCheckpoint,
                                child: const Text('Limpar Checkpoint'),
                              ),
                            if (_lastCheckpoint != null && _lastError != null)
                              const SizedBox(width: 8),
                            if (_lastError != null)
                              TextButton(
                                onPressed: _clearLastError,
                                child: const Text('Limpar Erro'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Última Localização Card - Sempre mostrar se tracking está ativo ou se há última localização
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Última Localização Enviada',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        if (_isTracking)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, size: 14, color: Colors.green.shade700),
                                const SizedBox(width: 4),
                                Text(
                                  'API OK',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_lastLatitude != null && _lastLongitude != null && _lastLatitude != 0.0 && _lastLongitude != 0.0) ...[
                      _buildInfoRow('Latitude', _lastLatitude!.toStringAsFixed(6)),
                      _buildInfoRow('Longitude', _lastLongitude!.toStringAsFixed(6)),
                      if (_lastAccuracy != null && _lastAccuracy! > 0)
                        _buildInfoRow('Precisão', '${_lastAccuracy!.toStringAsFixed(2)} m'),
                      _buildInfoRow('Horário', _formatDateTime(_lastUpdateTime) ?? 'N/A'),
                      if (_pendingCount > 0) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.cloud_upload, size: 16, color: Colors.orange[800]),
                              const SizedBox(width: 8),
                              Text(
                                'Pendentes: $_pendingCount',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange[800],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amber.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.hourglass_empty, color: Colors.amber.shade700, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _isTracking 
                                  ? 'Aguardando primeira localização ser enviada para API...'
                                  : 'Nenhuma localização enviada ainda. Inicie o rastreamento.',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.amber.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Botões de Controle - Melhorados
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _isTracking ? null : _startTracking,
                        icon: const Icon(Icons.play_arrow, size: 28),
                        label: const Text(
                          'Iniciar Rastreamento',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey[300],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                        ),
                      ),
                    ),
                    // OCULTO: Botão "Parar Rastreamento" - removido conforme solicitado
                    // const SizedBox(height: 12),
                    // SizedBox(
                    //   width: double.infinity,
                    //   height: 56,
                    //   child: ElevatedButton.icon(
                    //     onPressed: _isTracking ? _stopTracking : null,
                    //     icon: const Icon(Icons.stop, size: 28),
                    //     label: const Text(
                    //       'Parar Rastreamento',
                    //       style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    //     ),
                    //     style: ElevatedButton.styleFrom(
                    //       backgroundColor: Colors.red,
                    //       foregroundColor: Colors.white,
                    //       disabledBackgroundColor: Colors.grey[300],
                    //       shape: RoundedRectangleBorder(
                    //         borderRadius: BorderRadius.circular(12),
                    //       ),
                    //       elevation: 4,
                    //     ),
                    //   ),
                    // ),
                    // OCULTO: Switch "Iniciar automaticamente ao ligar" - removido conforme solicitado
                    // const SizedBox(height: 12),
                    // Card(
                    //   elevation: 2,
                    //   shape: RoundedRectangleBorder(
                    //     borderRadius: BorderRadius.circular(12),
                    //   ),
                    //   child: SwitchListTile(
                    //     title: const Text(
                    //       'Iniciar automaticamente ao ligar',
                    //       style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    //     ),
                    //     subtitle: Text(
                    //       _autoStartOnBoot 
                    //         ? 'O rastreamento iniciará automaticamente após reiniciar o celular'
                    //         : 'O rastreamento NÃO iniciará automaticamente após reiniciar',
                    //       style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    //     ),
                    //     value: _autoStartOnBoot,
                    //     onChanged: (value) {
                    //       _saveAutoStartOnBoot(value);
                    //     },
                    //     secondary: Icon(
                    //       _autoStartOnBoot ? Icons.power_settings_new : Icons.power_off,
                    //       color: _autoStartOnBoot ? Colors.green : Colors.grey,
                    //     ),
                    //   ),
                    // ),
                    // OCULTO: Aviso do Xiaomi - removido junto com o switch de auto-start
                    // if (_isXiaomi && _autoStartOnBoot) ...[
                    //   const SizedBox(height: 8),
                    //   Container(
                    //     padding: const EdgeInsets.all(12),
                    //     decoration: BoxDecoration(
                    //       color: Colors.orange[50],
                    //       borderRadius: BorderRadius.circular(8),
                    //       border: Border.all(color: Colors.orange[200]!),
                    //     ),
                    //     child: Row(
                    //       children: [
                    //         Icon(Icons.warning_amber_rounded, color: Colors.orange[800], size: 20),
                    //         const SizedBox(width: 8),
                    //         Expanded(
                    //           child: Text(
                    //             '⚠️ Em dispositivos Xiaomi/Redmi, é necessário ativar "Autostart" nas configurações MIUI para o auto-início funcionar.',
                    //             style: TextStyle(fontSize: 12, color: Colors.orange[900]),
                    //           ),
                    //         ),
                    //       ],
                    //     ),
                    //   ),
                    // ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Informações - Melhorado
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ℹ️ Informações',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('• Captura localização a cada 10 minutos'),
                    const Text('• Funciona em segundo plano (Foreground Service)'),
                    const Text('• Continua mesmo com app fechado'),
                    const Text('• Notificação persistente sempre visível'),
                    const SizedBox(height: 12),
                    const Text(
                      '⚠️ IMPORTANTE:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const Text('• Permita "Sempre" para localização'),
                    const Text('• Desative otimização de bateria'),
                    const Text('• Mantenha notificações ativas'),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Versão do App:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          _appVersion,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Versão no canto inferior direito
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'v$_appVersion',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 20,
            color: Colors.green,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'monospace',
                color: valueColor,
                fontWeight: valueColor != null ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

