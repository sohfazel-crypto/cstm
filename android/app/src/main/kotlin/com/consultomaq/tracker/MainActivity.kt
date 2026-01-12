package com.consultomaq.tracker

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.consultomaq.tracker.ServiceMonitor
import com.consultomaq.tracker.PersistentService
import com.consultomaq.tracker.TrackingWorker
import com.consultomaq.tracker.LocationTrackingService
import com.consultomaq.tracker.RestartReceiver
import android.os.Build
import androidx.core.content.ContextCompat

class MainActivity: FlutterActivity() {
    private val CHANNEL = "native_crash"
    private val MONITOR_CHANNEL = "service_monitor"
    private val WORKER_CHANNEL = "tracking_worker"
    private val NATIVE_TRACKING_CHANNEL = "native_tracking"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Channel para crash nativo
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getLastNativeCrash" -> {
                    try {
                        val prefs: SharedPreferences = getSharedPreferences("native_crash_prefs", Context.MODE_PRIVATE)
                        val title = prefs.getString("last_native_crash_title", null)
                        val message = prefs.getString("last_native_crash_message", null)
                        val stack = prefs.getString("last_native_crash_stack", null)
                        val time = prefs.getString("last_native_crash_time", null)
                        
                        if (title != null && message != null && stack != null && time != null) {
                            // Formatar como texto único
                            val crashText = buildString {
                                append("=== ÚLTIMO CRASH NATIVO (ANDROID) ===\n\n")
                                append("Título: $title\n")
                                append("Mensagem: $message\n")
                                append("Timestamp: $time\n\n")
                                append("=== STACK TRACE ===\n")
                                append(stack)
                                append("\n\n=== FIM DO CRASH ===\n")
                            }
                            result.success(crashText)
                        } else {
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao ler crash nativo: ${e.message}", null)
                    }
                }
                "clearLastNativeCrash" -> {
                    try {
                        val prefs: SharedPreferences = getSharedPreferences("native_crash_prefs", Context.MODE_PRIVATE)
                        prefs.edit().apply {
                            remove("last_native_crash_title")
                            remove("last_native_crash_message")
                            remove("last_native_crash_stack")
                            remove("last_native_crash_time")
                            apply()
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao limpar crash nativo: ${e.message}", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Channel para monitoramento do serviço
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MONITOR_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitoring" -> {
                    try {
                        ServiceMonitor.startMonitoring(this)
                        PersistentService.start(this) // Iniciar serviço persistente também
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao iniciar monitoramento: ${e.message}", null)
                    }
                }
                "stopMonitoring" -> {
                    try {
                        ServiceMonitor.stopMonitoring(this)
                        PersistentService.stop(this) // Parar serviço persistente também
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao parar monitoramento: ${e.message}", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Channel para WorkManager
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WORKER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    try {
                        TrackingWorker.start(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao iniciar WorkManager: ${e.message}", null)
                    }
                }
                "stop" -> {
                    try {
                        TrackingWorker.stop(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao parar WorkManager: ${e.message}", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Channel para serviço nativo de rastreamento
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_TRACKING_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startTracking" -> {
                    try {
                        val apiUrl = call.argument<String>("apiUrl") ?: ""
                        val deviceId = call.argument<String>("deviceId") ?: "unknown"
                        val deviceModel = call.argument<String>("deviceModel") ?: "Unknown"
                        val intervalSeconds = call.argument<Int>("intervalSeconds") ?: 600
                        
                        // Salvar parâmetros no SharedPreferences
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        prefs.edit().apply {
                            putString("flutter.api_url", apiUrl)
                            putString("flutter.device_id", deviceId)
                            putString("flutter.device_model", deviceModel)
                            putInt("flutter.update_interval_seconds", intervalSeconds)
                            putBoolean("flutter.tracking_enabled", true)
                            apply()
                        }
                        
                        // Iniciar serviço
                        val serviceIntent = Intent(this, LocationTrackingService::class.java).apply {
                            putExtra("api_url", apiUrl)
                            putExtra("device_id", deviceId)
                            putExtra("device_model", deviceModel)
                            putExtra("interval_seconds", intervalSeconds)
                        }
                        
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            ContextCompat.startForegroundService(this, serviceIntent)
                        } else {
                            startService(serviceIntent)
                        }
                        
                        // Iniciar watchdog
                        RestartReceiver.start(this)
                        
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao iniciar rastreamento: ${e.message}", null)
                    }
                }
                "stopTracking" -> {
                    try {
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        prefs.edit().putBoolean("flutter.tracking_enabled", false).apply()
                        
                        val serviceIntent = Intent(this, LocationTrackingService::class.java)
                        stopService(serviceIntent)
                        
                        // Parar watchdog
                        RestartReceiver.cancelAlarm(this)
                        
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao parar rastreamento: ${e.message}", null)
                    }
                }
                "isTrackingRunning" -> {
                    try {
                        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
                        val runningServices = activityManager.getRunningServices(Integer.MAX_VALUE)
                        
                        var isRunning = false
                        for (service in runningServices) {
                            if (service.service.className == "com.consultomaq.tracker.LocationTrackingService") {
                                isRunning = true
                                break
                            }
                        }
                        
                        result.success(isRunning)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao verificar status: ${e.message}", null)
                    }
                }
                "getLastNativeError" -> {
                    try {
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        val title = prefs.getString("last_native_error_title", null)
                        val message = prefs.getString("last_native_error_message", null)
                        val timestamp = prefs.getLong("last_native_error_timestamp", 0)
                        
                        if (title != null && message != null) {
                            val errorText = buildString {
                                append("=== ÚLTIMO ERRO NATIVO ===\n\n")
                                append("Título: $title\n")
                                append("Mensagem: $message\n")
                                if (timestamp > 0) {
                                    append("Timestamp: ${java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss", java.util.Locale.getDefault()).format(java.util.Date(timestamp))}\n")
                                }
                                append("\n=== FIM DO ERRO ===\n")
                            }
                            result.success(errorText)
                        } else {
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao ler erro nativo: ${e.message}", null)
                    }
                }
                "getSendStats" -> {
                    try {
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        val successfulSends = prefs.getInt("flutter.successful_sends_count", 0)
                        val lastSendTime = prefs.getLong("flutter.last_successful_send_time", 0)
                        
                        val stats = mapOf(
                            "successful_sends" to successfulSends,
                            "last_send_time" to lastSendTime,
                            "last_send_time_str" to if (lastSendTime > 0) {
                                java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss", java.util.Locale.getDefault()).format(java.util.Date(lastSendTime))
                            } else null
                        )
                        result.success(stats)
                    } catch (e: Exception) {
                        result.error("ERROR", "Erro ao ler estatísticas: ${e.message}", null)
                    }
                }
                "getLastLocation" -> {
                    try {
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        
                        // Ler como String (formato atual)
                        val latStr = prefs.getString("flutter.last_latitude", null)
                        val lngStr = prefs.getString("flutter.last_longitude", null)
                        val accuracyStr = prefs.getString("flutter.last_accuracy", null)
                        val timestamp = prefs.getLong("flutter.last_location_timestamp", 0)
                        val timestampStr = prefs.getString("flutter.last_location_timestamp_str", null)
                        
                        android.util.Log.i("MainActivity", "[getLastLocation] Valores lidos: latStr=$latStr, lngStr=$lngStr, timestamp=$timestamp")
                        
                        if (latStr != null && lngStr != null && latStr.isNotEmpty() && lngStr.isNotEmpty() && timestamp > 0) {
                            try {
                                val lat = latStr.toDouble()
                                val lng = lngStr.toDouble()
                                val accuracy = if (accuracyStr != null && accuracyStr.isNotEmpty()) {
                                    accuracyStr.toDoubleOrNull()
                                } else null
                                
                                android.util.Log.i("MainActivity", "[getLastLocation] ✅ Retornando: Lat=$lat, Lng=$lng")
                                
                                val locationMap = mapOf(
                                    "latitude" to lat,
                                    "longitude" to lng,
                                    "accuracy" to (accuracy ?: 0.0),
                                    "timestamp" to timestamp.toInt(),
                                    "timestamp_str" to (timestampStr ?: "")
                                )
                                result.success(locationMap)
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "[getLastLocation] ❌ Erro ao converter para double: ${e.message}")
                                result.success(null)
                            }
                        } else {
                            android.util.Log.w("MainActivity", "[getLastLocation] ⚠️ Dados não encontrados ou inválidos")
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "[getLastLocation] ❌ Erro: ${e.message}", e)
                        result.error("ERROR", "Erro ao ler última localização: ${e.message}", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Se foi iniciado após boot ou para reiniciar serviço
        if (intent.getBooleanExtra("from_boot", false) || 
            intent.getBooleanExtra("restart_service", false)) {
            // O Flutter verificará SharedPreferences e iniciará automaticamente
            // se o usuário tiver habilitado auto-start
        }
    }
}




