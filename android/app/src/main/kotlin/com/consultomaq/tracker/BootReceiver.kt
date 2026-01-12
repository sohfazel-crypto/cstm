package com.consultomaq.tracker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.*

/**
 * BroadcastReceiver que inicia automaticamente o rastreamento após reiniciar o celular
 * (sem precisar abrir o app)
 */
class BootReceiver : BroadcastReceiver() {
    private val TAG = "BootReceiver"

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        Log.i(TAG, "[BOOT] Received action: $action")

        if (action == Intent.ACTION_BOOT_COMPLETED || 
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_PACKAGE_REPLACED) {

            try {
                val prefs: SharedPreferences = context.getSharedPreferences(
                    "FlutterSharedPreferences",
                    Context.MODE_PRIVATE
                )
                
                // Verificar ambas as flags: tracking_enabled E auto_start_on_boot
                val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
                val autoStartOnBoot = prefs.getBoolean("flutter.auto_start_on_boot", true) // Default: true
                
                Log.i(TAG, "[BOOT] tracking_enabled: $trackingEnabled, auto_start_on_boot: $autoStartOnBoot")
                
                // Registrar tentativa de boot
                val timestamp = System.currentTimeMillis()
                val dateFormat = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
                prefs.edit().putLong("last_boot_start_attempt_time", timestamp).apply()
                
                if (trackingEnabled && autoStartOnBoot) {
                    Log.i(TAG, "[BOOT] ✅ Ambas flags ativas - iniciando automaticamente...")
                    prefs.edit().putString("last_boot_start_result", "ATTEMPTING").apply()
                    
                    // Aguardar alguns segundos após boot (sistema precisa inicializar completamente)
                    // Alguns dispositivos (especialmente MIUI) podem precisar de mais tempo
                    Handler(Looper.getMainLooper()).postDelayed({
                        try {
                            val result = startTrackingServiceAfterBoot(context)
                            prefs.edit().putString("last_boot_start_result", if (result) "SUCCESS" else "FAILED").apply()
                        } catch (e: Exception) {
                            Log.e(TAG, "[BOOT] ❌ Erro ao iniciar serviço: ${e.message}", e)
                            prefs.edit().putString("last_boot_start_result", "ERROR: ${e.message}").apply()
                            
                            // Salvar erro nativo
                            prefs.edit().apply {
                                putString("last_native_error_title", "Erro ao iniciar após boot")
                                putString("last_native_error_message", e.message ?: "Erro desconhecido")
                                putLong("last_native_error_timestamp", System.currentTimeMillis())
                                apply()
                            }
                            
                            // Tentar novamente após mais tempo (fallback)
                            Handler(Looper.getMainLooper()).postDelayed({
                                try {
                                    val result2 = startTrackingServiceAfterBoot(context)
                                    prefs.edit().putString("last_boot_start_result", if (result2) "SUCCESS (retry)" else "FAILED (retry)").apply()
                                } catch (e2: Exception) {
                                    Log.e(TAG, "[BOOT] ❌ Erro na tentativa 2: ${e2.message}", e2)
                                    prefs.edit().putString("last_boot_start_result", "ERROR (retry): ${e2.message}").apply()
                                }
                            }, 30000) // 30 segundos após a primeira tentativa
                        }
                    }, 20000) // Aguardar 20 segundos após boot
                    
                } else {
                    val reason = when {
                        !trackingEnabled && !autoStartOnBoot -> "tracking_enabled=false e auto_start_on_boot=false"
                        !trackingEnabled -> "tracking_enabled=false"
                        else -> "auto_start_on_boot=false"
                    }
                    Log.i(TAG, "[BOOT] ⏭️ Não iniciando automaticamente: $reason")
                    prefs.edit().putString("last_boot_start_result", "SKIPPED: $reason").apply()
                }
            } catch (e: Exception) {
                Log.e(TAG, "[BOOT] ❌ Erro geral: ${e.message}", e)
                val prefs: SharedPreferences = context.getSharedPreferences(
                    "FlutterSharedPreferences",
                    Context.MODE_PRIVATE
                )
                prefs.edit().putString("last_boot_start_result", "EXCEPTION: ${e.message}").apply()
            }
        }
    }
    
    /**
     * Inicia o serviço de rastreamento diretamente (sem abrir o app)
     * Retorna true se iniciou com sucesso, false caso contrário
     */
    private fun startTrackingServiceAfterBoot(context: Context): Boolean {
        try {
            val prefs: SharedPreferences = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            
            // Obter parâmetros salvos
            val apiUrl = prefs.getString("flutter.api_url", "") ?: ""
            val deviceId = prefs.getString("flutter.device_id", "") ?: "unknown"
            val deviceModel = prefs.getString("flutter.device_model", "Unknown") ?: "Unknown"
            val intervalSeconds = prefs.getInt("flutter.update_interval_seconds", 600)
            
            Log.i(TAG, "[BOOT] Parâmetros: apiUrl=$apiUrl, deviceId=$deviceId, deviceModel=$deviceModel, interval=$intervalSeconds")
            
            // Criar intent para iniciar o serviço nativo de rastreamento
            val serviceIntent = Intent(context, LocationTrackingService::class.java).apply {
                putExtra("api_url", apiUrl)
                putExtra("device_id", deviceId)
                putExtra("device_model", deviceModel)
                putExtra("interval_seconds", intervalSeconds)
            }
            
            // Iniciar serviço em foreground (Android 8.0+)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ContextCompat.startForegroundService(context, serviceIntent)
                Log.i(TAG, "[BOOT] ✅ LocationTrackingService iniciado (foreground)")
            } else {
                context.startService(serviceIntent)
                Log.i(TAG, "[BOOT] ✅ LocationTrackingService iniciado")
            }
            
            // Iniciar watchdog (RestartReceiver) para monitorar o serviço
            RestartReceiver.start(context)
            Log.i(TAG, "[BOOT] ✅ Watchdog iniciado")
            
            return true
            
        } catch (e: SecurityException) {
            Log.e(TAG, "[BOOT] ❌ Sem permissão para iniciar serviço: ${e.message}", e)
            // Salvar erro
            val prefs: SharedPreferences = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            prefs.edit().apply {
                putString("last_native_error_title", "Sem permissão após boot")
                putString("last_native_error_message", "SecurityException: ${e.message}")
                putLong("last_native_error_timestamp", System.currentTimeMillis())
                apply()
            }
            return false
        } catch (e: Exception) {
            Log.e(TAG, "[BOOT] ❌ Erro ao iniciar serviço: ${e.message}", e)
            // Salvar erro
            val prefs: SharedPreferences = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            prefs.edit().apply {
                putString("last_native_error_title", "Erro ao iniciar após boot")
                putString("last_native_error_message", "${e.javaClass.simpleName}: ${e.message}")
                putLong("last_native_error_timestamp", System.currentTimeMillis())
                apply()
            }
            return false
        }
    }
}
