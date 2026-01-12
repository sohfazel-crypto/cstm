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
 * Monitor que verifica periodicamente se o serviço de rastreamento está rodando
 * e reinicia automaticamente se necessário (especialmente para MIUI que mata serviços)
 */
class ServiceMonitor : BroadcastReceiver() {
    private val TAG = "ServiceMonitor"
    private val CHANNEL = "service_monitor"
    
    override fun onReceive(context: Context, intent: Intent) {
        try {
            Log.i(TAG, "[MONITOR] Verificando serviço...")
            
            val prefs: SharedPreferences = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
            
            if (!trackingEnabled) {
                Log.i(TAG, "[MONITOR] Rastreamento desabilitado - não reiniciando")
                return
            }
            
            // Verificar se o serviço está rodando
            val isRunning = checkServiceRunning(context)
            
            if (!isRunning) {
                Log.w(TAG, "[MONITOR] ⚠️ Serviço não está rodando mas deveria estar - REINICIANDO")
                restartService(context)
            } else {
                Log.i(TAG, "[MONITOR] ✅ Serviço está rodando normalmente")
            }
            
            // Agendar próxima verificação (a cada 1 minuto)
            scheduleNextCheck(context)
            
        } catch (e: Exception) {
            Log.e(TAG, "[MONITOR] ❌ Erro: ${e.message}", e)
        }
    }
    
    private fun checkServiceRunning(context: Context): Boolean {
        return try {
            // Verificar se o serviço está rodando verificando a flag e tentando acessar o serviço
            val prefs: SharedPreferences = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
            
            if (!trackingEnabled) {
                return false
            }
            
            // Tentar verificar se o processo do serviço está rodando
            // Se a flag está true mas o serviço não está rodando, retornar false
            // (isso será detectado e o serviço será reiniciado)
            val activityManager = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            val runningServices = activityManager.getRunningServices(Integer.MAX_VALUE)
            
            for (service in runningServices) {
                if (service.service.className.contains("BackgroundService")) {
                    Log.i(TAG, "[MONITOR] Serviço encontrado rodando: ${service.service.className}")
                    return true
                }
            }
            
            Log.w(TAG, "[MONITOR] Serviço não encontrado na lista de serviços rodando")
            false
        } catch (e: Exception) {
            Log.e(TAG, "[MONITOR] Erro ao verificar serviço: ${e.message}", e)
            // Em caso de erro, assumir que não está rodando para forçar reinício
            false
        }
    }
    
    private fun restartService(context: Context) {
        try {
            Log.i(TAG, "[MONITOR] Reiniciando serviço...")
            
            // Iniciar MainActivity que verificará a flag e iniciará o serviço
            val intent = Intent(context, MainActivity::class.java)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            intent.putExtra("restart_service", true)
            
            // Para MIUI, usar Handler para garantir que funcione
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    context.startActivity(intent)
                    Log.i(TAG, "[MONITOR] ✅ MainActivity iniciada para reiniciar serviço")
                } catch (e: Exception) {
                    Log.e(TAG, "[MONITOR] ❌ Erro ao iniciar MainActivity: ${e.message}", e)
                }
            }, 500)
            
        } catch (e: Exception) {
            Log.e(TAG, "[MONITOR] ❌ Erro ao reiniciar serviço: ${e.message}", e)
        }
    }
    
    
    companion object {
        private const val REQUEST_CODE = 9999
        private const val INTERVAL_MS = 30_000L // 30 segundos (mais frequente para MIUI)
        
        fun scheduleNextCheck(context: Context) {
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val intent = Intent(context, ServiceMonitor::class.java)
                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    REQUEST_CODE,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                
                val triggerTime = System.currentTimeMillis() + INTERVAL_MS
                
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerTime,
                        pendingIntent
                    )
                } else {
                    alarmManager.setExact(
                        AlarmManager.RTC_WAKEUP,
                        triggerTime,
                        pendingIntent
                    )
                }
                
                Log.i("ServiceMonitor", "[SCHEDULE] Próxima verificação agendada em 1 minuto")
            } catch (e: Exception) {
                Log.e("ServiceMonitor", "[SCHEDULE] Erro ao agendar: ${e.message}", e)
            }
        }
        
        fun startMonitoring(context: Context) {
            try {
                val prefs: SharedPreferences = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
                
                if (trackingEnabled) {
                    scheduleNextCheck(context)
                    Log.i("ServiceMonitor", "[START] Monitoramento iniciado")
                } else {
                    Log.i("ServiceMonitor", "[START] Rastreamento desabilitado - monitoramento não iniciado")
                }
            } catch (e: Exception) {
                Log.e("ServiceMonitor", "[START] Erro ao iniciar monitoramento: ${e.message}", e)
            }
        }
        
        fun stopMonitoring(context: Context) {
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val intent = Intent(context, ServiceMonitor::class.java)
                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    REQUEST_CODE,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                
                alarmManager.cancel(pendingIntent)
                Log.i("ServiceMonitor", "[STOP] Monitoramento parado")
            } catch (e: Exception) {
                Log.e("ServiceMonitor", "[STOP] Erro ao parar monitoramento: ${e.message}", e)
            }
        }
    }
}

