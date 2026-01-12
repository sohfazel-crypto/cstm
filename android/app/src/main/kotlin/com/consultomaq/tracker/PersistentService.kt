package com.consultomaq.tracker

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.IBinder
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * Serviço persistente que mantém o processo vivo e reinicia o serviço de rastreamento
 * se necessário (especialmente para MIUI que mata processos agressivamente)
 */
class PersistentService : Service() {
    private val TAG = "PersistentService"
    
    override fun onCreate() {
        super.onCreate()
        Log.i(TAG, "[PERSISTENT] Serviço criado")
        
        // Manter serviço em foreground com notificação mínima
        // Usar ID diferente (998) para não conflitar com LocationTrackingService (999)
        startForeground(998, android.app.Notification.Builder(this, "persistent_channel")
            .setContentTitle("Rastreamento")
            .setContentText("Monitorando")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setPriority(android.app.Notification.PRIORITY_LOW)
            .setOngoing(true)
            .build())
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.i(TAG, "[PERSISTENT] Serviço iniciado")
        
        // Verificar se o serviço de rastreamento está rodando
        checkAndRestartTrackingService()
        
        // Retornar START_STICKY para ser reiniciado se morto
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.w(TAG, "[PERSISTENT] ⚠️ Serviço foi destruído - tentando reiniciar")
        
        // Tentar reiniciar o serviço
        try {
            val restartIntent = Intent(this, PersistentService::class.java)
            startService(restartIntent)
        } catch (e: Exception) {
            Log.e(TAG, "[PERSISTENT] Erro ao reiniciar: ${e.message}", e)
        }
    }
    
    private fun checkAndRestartTrackingService() {
        try {
            val prefs: SharedPreferences = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
            
            if (!trackingEnabled) {
                Log.i(TAG, "[PERSISTENT] Rastreamento desabilitado")
                stopSelf()
                return
            }
            
            // Verificar se o serviço de rastreamento está rodando
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            val runningServices = activityManager.getRunningServices(Integer.MAX_VALUE)
            
            var isTrackingServiceRunning = false
            for (service in runningServices) {
                if (service.service.className.contains("BackgroundService")) {
                    isTrackingServiceRunning = true
                    Log.i(TAG, "[PERSISTENT] ✅ Serviço de rastreamento está rodando")
                    break
                }
            }
            
            if (!isTrackingServiceRunning) {
                Log.w(TAG, "[PERSISTENT] ⚠️ Serviço de rastreamento não está rodando - REINICIANDO")
                restartTrackingService()
            }
        } catch (e: Exception) {
            Log.e(TAG, "[PERSISTENT] Erro ao verificar serviço: ${e.message}", e)
        }
    }
    
    private fun restartTrackingService() {
        try {
            // Iniciar MainActivity que verificará a flag e iniciará o serviço
            val intent = Intent(this, MainActivity::class.java)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            intent.putExtra("restart_service", true)
            
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    startActivity(intent)
                    Log.i(TAG, "[PERSISTENT] ✅ MainActivity iniciada para reiniciar serviço")
                } catch (e: Exception) {
                    Log.e(TAG, "[PERSISTENT] ❌ Erro ao iniciar MainActivity: ${e.message}", e)
                }
            }, 500)
        } catch (e: Exception) {
            Log.e(TAG, "[PERSISTENT] ❌ Erro ao reiniciar serviço: ${e.message}", e)
        }
    }
    
    companion object {
        fun start(context: Context) {
            try {
                val intent = Intent(context, PersistentService::class.java)
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                Log.i("PersistentService", "[START] Serviço persistente iniciado")
            } catch (e: Exception) {
                Log.e("PersistentService", "[START] Erro: ${e.message}", e)
            }
        }
        
        fun stop(context: Context) {
            try {
                val intent = Intent(context, PersistentService::class.java)
                context.stopService(intent)
                Log.i("PersistentService", "[STOP] Serviço persistente parado")
            } catch (e: Exception) {
                Log.e("PersistentService", "[STOP] Erro: ${e.message}", e)
            }
        }
    }
}


