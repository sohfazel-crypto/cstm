package com.consultomaq.tracker

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log

/**
 * BroadcastReceiver que funciona como watchdog para reiniciar o serviço
 * se ele for morto pelo sistema (especialmente MIUI)
 */
class RestartReceiver : BroadcastReceiver() {
    private val TAG = "RestartReceiver"
    
    override fun onReceive(context: Context, intent: Intent) {
        try {
            Log.i(TAG, "[WATCHDOG] Verificando serviço...")
            
            val prefs: SharedPreferences = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
            
            if (!trackingEnabled) {
                Log.i(TAG, "[WATCHDOG] Rastreamento desabilitado - cancelando alarm")
                cancelAlarm(context)
                return
            }
            
            // Verificar se o serviço está rodando
            val activityManager = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            val runningServices = activityManager.getRunningServices(Integer.MAX_VALUE)
            
            var isServiceRunning = false
            for (service in runningServices) {
                if (service.service.className == "com.consultomaq.tracker.LocationTrackingService") {
                    isServiceRunning = true
                    Log.i(TAG, "[WATCHDOG] ✅ Serviço está rodando")
                    break
                }
            }
            
            if (!isServiceRunning) {
                Log.w(TAG, "[WATCHDOG] ⚠️ Serviço NÃO está rodando mas deveria estar - REINICIANDO")
                restartService(context)
            }
            
            // Agendar próxima verificação
            scheduleNextCheck(context)
            
        } catch (e: Exception) {
            Log.e(TAG, "[WATCHDOG] ❌ Erro: ${e.message}", e)
        }
    }
    
    private fun restartService(context: Context) {
        try {
            Log.i(TAG, "[WATCHDOG] Reiniciando serviço...")
            
            val prefs: SharedPreferences = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            
            val apiUrl = prefs.getString("flutter.api_url", "") ?: ""
            val deviceId = prefs.getString("flutter.device_id", "") ?: "unknown"
            val deviceModel = prefs.getString("flutter.device_model", "Unknown") ?: "Unknown"
            val intervalSeconds = prefs.getInt("flutter.update_interval_seconds", 600)
            
            val serviceIntent = Intent(context, LocationTrackingService::class.java).apply {
                putExtra("api_url", apiUrl)
                putExtra("device_id", deviceId)
                putExtra("device_model", deviceModel)
                putExtra("interval_seconds", intervalSeconds)
            }
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
            
            Log.i(TAG, "[WATCHDOG] ✅ Serviço reiniciado")
        } catch (e: Exception) {
            Log.e(TAG, "[WATCHDOG] ❌ Erro ao reiniciar serviço: ${e.message}", e)
        }
    }
    
    companion object {
        private const val REQUEST_CODE = 8888
        private const val INTERVAL_MINUTES = 2L // Verificar a cada 2 minutos
        private const val TAG = "RestartReceiver"
        
        fun scheduleNextCheck(context: Context) {
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val intent = Intent(context, RestartReceiver::class.java)
                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    REQUEST_CODE,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                
                val triggerTime = System.currentTimeMillis() + (INTERVAL_MINUTES * 60 * 1000)
                
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerTime,
                        pendingIntent
                    )
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerTime, pendingIntent)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerTime, pendingIntent)
                }
                
                Log.i(TAG, "[SCHEDULE] Próxima verificação agendada em $INTERVAL_MINUTES minutos")
            } catch (e: Exception) {
                Log.e(TAG, "[SCHEDULE] Erro ao agendar: ${e.message}", e)
            }
        }
        
        fun start(context: Context) {
            try {
                val prefs: SharedPreferences = context.getSharedPreferences(
                    "FlutterSharedPreferences",
                    Context.MODE_PRIVATE
                )
                val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
                
                if (trackingEnabled) {
                    scheduleNextCheck(context)
                    Log.i(TAG, "[START] Watchdog iniciado")
                } else {
                    Log.i(TAG, "[START] Rastreamento desabilitado - watchdog não iniciado")
                }
            } catch (e: Exception) {
                Log.e(TAG, "[START] Erro ao iniciar watchdog: ${e.message}", e)
            }
        }
        
        fun cancelAlarm(context: Context) {
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val intent = Intent(context, RestartReceiver::class.java)
                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    REQUEST_CODE,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                
                alarmManager.cancel(pendingIntent)
                Log.i(TAG, "[STOP] Watchdog cancelado")
            } catch (e: Exception) {
                Log.e(TAG, "[STOP] Erro ao cancelar watchdog: ${e.message}", e)
            }
        }
    }
}

