package com.consultomaq.tracker

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.util.Log
import androidx.work.Worker
import androidx.work.WorkerParameters
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import java.util.concurrent.TimeUnit

/**
 * Worker que verifica periodicamente se o serviço de rastreamento está rodando
 * e reinicia se necessário (especialmente para MIUI que mata processos)
 */
class TrackingWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    private val TAG = "TrackingWorker"
    
    override fun doWork(): Result {
        try {
            Log.i(TAG, "[WORKER] Verificando serviço de rastreamento...")
            
            val prefs: SharedPreferences = applicationContext.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
            
            if (!trackingEnabled) {
                Log.i(TAG, "[WORKER] Rastreamento desabilitado - não fazendo nada")
                return Result.success()
            }
            
            // Verificar se o serviço está rodando
            val activityManager = applicationContext.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            val runningServices = activityManager.getRunningServices(Integer.MAX_VALUE)
            
            var isServiceRunning = false
            for (service in runningServices) {
                if (service.service.className.contains("BackgroundService")) {
                    isServiceRunning = true
                    Log.i(TAG, "[WORKER] ✅ Serviço está rodando")
                    break
                }
            }
            
            if (!isServiceRunning) {
                Log.w(TAG, "[WORKER] ⚠️ Serviço NÃO está rodando mas deveria estar - REINICIANDO")
                restartTrackingService()
            }
            
            // Agendar próxima verificação (15 minutos)
            scheduleNextCheck()
            
            return Result.success()
        } catch (e: Exception) {
            Log.e(TAG, "[WORKER] ❌ Erro: ${e.message}", e)
            // Retornar retry para tentar novamente
            return Result.retry()
        }
    }
    
    private fun restartTrackingService() {
        try {
            Log.i(TAG, "[WORKER] Reiniciando serviço de rastreamento...")
            
            // Iniciar MainActivity que verificará a flag e iniciará o serviço
            val intent = Intent(applicationContext, MainActivity::class.java)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            intent.putExtra("restart_service", true)
            
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    applicationContext.startActivity(intent)
                    Log.i(TAG, "[WORKER] ✅ MainActivity iniciada para reiniciar serviço")
                } catch (e: Exception) {
                    Log.e(TAG, "[WORKER] ❌ Erro ao iniciar MainActivity: ${e.message}", e)
                }
            }, 500)
            
        } catch (e: Exception) {
            Log.e(TAG, "[WORKER] ❌ Erro ao reiniciar serviço: ${e.message}", e)
        }
    }
    
    private fun scheduleNextCheck() {
        try {
            val workRequest = OneTimeWorkRequestBuilder<TrackingWorker>()
                .setInitialDelay(15, TimeUnit.MINUTES)
                .build()
            
            WorkManager.getInstance(applicationContext).enqueue(workRequest)
            Log.i(TAG, "[WORKER] Próxima verificação agendada em 15 minutos")
        } catch (e: Exception) {
            Log.e(TAG, "[WORKER] Erro ao agendar próxima verificação: ${e.message}", e)
        }
    }
    
    companion object {
        private const val WORK_NAME = "tracking_worker"
        
        fun start(context: Context) {
            try {
                val prefs: SharedPreferences = context.getSharedPreferences(
                    "FlutterSharedPreferences",
                    Context.MODE_PRIVATE
                )
                val trackingEnabled = prefs.getBoolean("flutter.tracking_enabled", false)
                
                if (!trackingEnabled) {
                    Log.i("TrackingWorker", "[START] Rastreamento desabilitado - não iniciando worker")
                    return
                }
                
                // Cancelar worker anterior se existir
                WorkManager.getInstance(context).cancelUniqueWork(WORK_NAME)
                
                // Agendar primeiro check em 15 minutos
                val workRequest = OneTimeWorkRequestBuilder<TrackingWorker>()
                    .setInitialDelay(15, TimeUnit.MINUTES)
                    .build()
                
                WorkManager.getInstance(context).enqueueUniqueWork(
                    WORK_NAME,
                    androidx.work.ExistingWorkPolicy.REPLACE,
                    workRequest
                )
                
                Log.i("TrackingWorker", "[START] Worker iniciado - primeira verificação em 15 minutos")
            } catch (e: Exception) {
                Log.e("TrackingWorker", "[START] Erro: ${e.message}", e)
            }
        }
        
        fun stop(context: Context) {
            try {
                WorkManager.getInstance(context).cancelUniqueWork(WORK_NAME)
                Log.i("TrackingWorker", "[STOP] Worker parado")
            } catch (e: Exception) {
                Log.e("TrackingWorker", "[STOP] Erro: ${e.message}", e)
            }
        }
    }
}



