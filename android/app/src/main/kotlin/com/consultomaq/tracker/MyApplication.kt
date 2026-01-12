package com.consultomaq.tracker

import android.app.Application
import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import java.io.PrintWriter
import java.io.StringWriter
import java.text.SimpleDateFormat
import java.util.*

class MyApplication : Application() {
    
    override fun onCreate() {
        super.onCreate()
        
        // Salvar handler padrão ANTES de substituir
        val defaultHandler = Thread.getDefaultUncaughtExceptionHandler()
        
        // Instalar handler para capturar crashes nativos
        Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
            try {
                // Gerar stacktrace completa
                val sw = StringWriter()
                val pw = PrintWriter(sw)
                throwable.printStackTrace(pw)
                val stackTrace = sw.toString()
                
                // Obter informações do erro
                val title = throwable.javaClass.simpleName
                val message = throwable.message ?: "Sem mensagem"
                
                // Timestamp
                val timestamp = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
                    timeZone = TimeZone.getTimeZone("UTC")
                }.format(Date())
                
                // Salvar em SharedPreferences
                val prefs: SharedPreferences = getSharedPreferences("native_crash_prefs", Context.MODE_PRIVATE)
                prefs.edit().apply {
                    putString("last_native_crash_title", title)
                    putString("last_native_crash_message", message)
                    putString("last_native_crash_stack", stackTrace)
                    putString("last_native_crash_time", timestamp)
                    apply() // Usar apply() para não bloquear
                }
                
                // Logar para debug (se tiver acesso a logcat)
                Log.e("NativeCrash", "Crash nativo capturado: $title")
                Log.e("NativeCrash", "Mensagem: $message")
                Log.e("NativeCrash", "Stack trace:\n$stackTrace")
                
            } catch (e: Exception) {
                // Se falhar ao salvar, pelo menos logar
                Log.e("NativeCrash", "Erro ao salvar crash nativo: ${e.message}")
            }
            
            // Chamar handler padrão para o Android finalizar normalmente
            if (defaultHandler != null) {
                defaultHandler.uncaughtException(thread, throwable)
            } else {
                // Se não houver handler padrão, finalizar processo
                android.os.Process.killProcess(android.os.Process.myPid())
                System.exit(1)
            }
        }
    }
}

