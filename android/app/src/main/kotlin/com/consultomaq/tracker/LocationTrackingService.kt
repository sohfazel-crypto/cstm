package com.consultomaq.tracker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.location.Location
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import okhttp3.*
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.*
import java.util.concurrent.TimeUnit

/**
 * Serviço nativo de rastreamento de localização em foreground
 * Usa FusedLocationProviderClient diretamente (mais robusto que flutter_background_service)
 */
class LocationTrackingService : Service() {
    private val TAG = "LocationTrackingService"
    private val CHANNEL_ID = "location_tracking_channel"
    private val NOTIFICATION_ID = 999
    private val BINDER = LocalBinder()
    
    private lateinit var fusedLocationClient: FusedLocationProviderClient
    private lateinit var locationCallback: LocationCallback
    private lateinit var prefs: SharedPreferences
    private lateinit var httpClient: OkHttpClient
    
    private var apiUrl: String = ""
    private var deviceId: String = ""
    private var deviceModel: String = ""
    private var updateIntervalSeconds: Int = 600 // 10 minutos padrão
    private var isRunning = false
    private var lastLocation: Location? = null
    private var lastSentLocation: Location? = null // Última localização enviada (para filtro de duplicatas)
    private var lastSentTimestamp: Long = 0 // Timestamp da última localização enviada
    private var hasReceivedFirstLocation = false
    private var successfulSendsCount: Int = 0 // Contador de envios bem-sucedidos
    
    inner class LocalBinder : Binder() {
        fun getService(): LocationTrackingService = this@LocationTrackingService
    }
    
    override fun onCreate() {
        super.onCreate()
        Log.i(TAG, "[SERVICE] onCreate()")
        
        prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        fusedLocationClient = LocationServices.getFusedLocationProviderClient(this)
        httpClient = OkHttpClient.Builder()
            .connectTimeout(10, TimeUnit.SECONDS)
            .writeTimeout(10, TimeUnit.SECONDS)
            .readTimeout(10, TimeUnit.SECONDS)
            .build()
        
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification("Iniciando..."))
        
        Log.i(TAG, "[SERVICE] ✅ Serviço criado")
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.i(TAG, "[SERVICE] onStartCommand()")
        
        // Obter parâmetros
        apiUrl = intent?.getStringExtra("api_url") ?: prefs.getString("flutter.api_url", "") ?: ""
        deviceId = intent?.getStringExtra("device_id") ?: prefs.getString("flutter.device_id", "") ?: "unknown"
        deviceModel = intent?.getStringExtra("device_model") ?: prefs.getString("flutter.device_model", "Unknown") ?: "Unknown"
        updateIntervalSeconds = intent?.getIntExtra("interval_seconds", 600) ?: 600
        
        // Log dos parâmetros recebidos
        Log.i(TAG, "[SERVICE] Parâmetros recebidos:")
        Log.i(TAG, "[SERVICE]   apiUrl: $apiUrl")
        Log.i(TAG, "[SERVICE]   deviceId: $deviceId")
        Log.i(TAG, "[SERVICE]   deviceModel: $deviceModel")
        Log.i(TAG, "[SERVICE]   updateIntervalSeconds: $updateIntervalSeconds")
        
        if (apiUrl.isEmpty()) {
            Log.e(TAG, "[SERVICE] ❌ ERRO: apiUrl está vazio! Não será possível enviar localizações.")
        }
        
        // Carregar última localização salva e atualizar notificação
        loadAndDisplayLastLocation()
        
        // Resetar estado de envio quando inicia rastreamento
        lastSentLocation = null
        lastSentTimestamp = 0
        hasReceivedFirstLocation = false
        
        // Iniciar rastreamento
        startLocationTracking()
        
        // Retornar START_STICKY para reiniciar se morto
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder {
        return BINDER
    }
    
    override fun onDestroy() {
        Log.w(TAG, "[SERVICE] onDestroy() - parando rastreamento")
        stopLocationTracking()
        super.onDestroy()
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Rastreamento",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Notificação de rastreamento ativo"
                setShowBadge(false)
            }
            
            val notificationManager = getSystemService(NotificationManager::class.java)
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun createNotification(content: String): Notification {
        val intent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Rastreamento Ativo")
            .setContentText(content)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(pendingIntent)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()
    }
    
    private fun updateNotification(content: String) {
        try {
            val notification = createNotification(content)
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            
            // Sempre usar startForeground para atualizar a notificação do foreground service
            // Isso garante que a notificação seja atualizada corretamente, mesmo após o boot
            startForeground(NOTIFICATION_ID, notification)
            
            // Também notificar diretamente para garantir que seja atualizada
            notificationManager.notify(NOTIFICATION_ID, notification)
            
            Log.d(TAG, "[NOTIFICATION] Atualizada: $content")
        } catch (e: Exception) {
            Log.e(TAG, "[SERVICE] Erro ao atualizar notificação: ${e.message}", e)
        }
    }
    
    private fun startLocationTracking() {
        if (isRunning) {
            Log.w(TAG, "[SERVICE] Já está rodando")
            return
        }
        
        try {
            Log.i(TAG, "[SERVICE] Iniciando rastreamento...")
            
            // Criar LocationRequest
            // Usar balanced power para melhor compatibilidade com MIUI
            val locationRequest = LocationRequest.Builder(Priority.PRIORITY_BALANCED_POWER_ACCURACY, updateIntervalSeconds * 1000L)
                .setWaitForAccurateLocation(false)
                .setMinUpdateIntervalMillis(30000) // Mínimo 30 segundos
                .setMaxUpdateDelayMillis(updateIntervalSeconds * 2000L)
                .build()
            
            // Criar LocationCallback
            locationCallback = object : LocationCallback() {
                override fun onLocationResult(locationResult: LocationResult) {
                    super.onLocationResult(locationResult)
                    val location = locationResult.lastLocation
                    if (location != null) {
                        handleLocationUpdate(location)
                    }
                }
            }
            
            // Solicitar atualizações de localização
            fusedLocationClient.requestLocationUpdates(
                locationRequest,
                locationCallback,
                Looper.getMainLooper()
            )
            
            isRunning = true
            hasReceivedFirstLocation = false
            // Resetar estado de envio quando inicia rastreamento
            lastSentLocation = null
            lastSentTimestamp = 0
            Log.i(TAG, "[SERVICE] ✅ Rastreamento iniciado (estado de envio resetado)")
            
            // Obter localização atual imediatamente
            try {
                fusedLocationClient.lastLocation.addOnSuccessListener { location ->
                    if (location != null) {
                        handleLocationUpdate(location)
                    } else {
                        Log.w(TAG, "[SERVICE] Última localização não disponível - aguardando primeira atualização")
                    }
                }.addOnFailureListener { e ->
                    Log.w(TAG, "[SERVICE] Erro ao obter última localização: ${e.message}")
                }
            } catch (e: Exception) {
                Log.w(TAG, "[SERVICE] Erro ao obter localização atual: ${e.message}")
            }
            
            // Timeout: se não receber localização em 60 segundos, atualizar notificação
            android.os.Handler(Looper.getMainLooper()).postDelayed({
                if (!hasReceivedFirstLocation) {
                    Log.w(TAG, "[SERVICE] Timeout: ainda não recebeu primeira localização")
                    updateNotification("Aguardando localização...")
                }
            }, 60000) // 60 segundos
            
        } catch (e: SecurityException) {
            Log.e(TAG, "[SERVICE] ❌ Sem permissão de localização: ${e.message}", e)
            updateNotification("Sem permissão de localização")
            saveLastError("Sem permissão de localização", e.toString())
        } catch (e: Exception) {
            Log.e(TAG, "[SERVICE] ❌ Erro ao iniciar rastreamento: ${e.message}", e)
            updateNotification("Erro ao iniciar")
            saveLastError("Erro ao iniciar rastreamento", e.toString())
        }
    }
    
    private fun stopLocationTracking() {
        if (!isRunning) {
            return
        }
        
        try {
            Log.i(TAG, "[SERVICE] Parando rastreamento...")
            fusedLocationClient.removeLocationUpdates(locationCallback)
            isRunning = false
            Log.i(TAG, "[SERVICE] ✅ Rastreamento parado")
        } catch (e: Exception) {
            Log.e(TAG, "[SERVICE] Erro ao parar rastreamento: ${e.message}", e)
        }
    }
    
    /**
     * Envia localização para API usando endpoint /batch
     * Pode incluir localizações pendentes também se houver
     */
    private fun sendLocationToApi(location: Location, timestamp: Long) {
        Log.i(TAG, "[API] ========================================")
        Log.i(TAG, "[API] Enviando localização para API (batch)")
        
        try {
            // Verificar se há localizações pendentes salvas localmente
            val pendingLocations = mutableListOf<Pair<Location, Long>>()
            try {
                val locationsJson = prefs.getString("pending_locations", "[]") ?: "[]"
                if (locationsJson != "[]" && locationsJson.isNotEmpty()) {
                    val locationsArray = org.json.JSONArray(locationsJson)
                    // Pegar até 19 pendentes (total máximo 20 com a nova)
                    val maxPending = minOf(19, locationsArray.length())
                    for (i in 0 until maxPending) {
                        val locObj = locationsArray.getJSONObject(i)
                        // Criar Location dummy (só precisamos dos valores)
                        val pendingLocation = Location("pending")
                        pendingLocation.latitude = locObj.getDouble("lat")
                        pendingLocation.longitude = locObj.getDouble("lng")
                        pendingLocation.accuracy = locObj.getDouble("acc").toFloat()
                        val pendingTs = locObj.getLong("ts")
                        pendingLocations.add(Pair(pendingLocation, pendingTs))
                    }
                    Log.i(TAG, "[API] Incluindo ${maxPending} localizações pendentes no batch")
                }
            } catch (e: Exception) {
                Log.w(TAG, "[API] Erro ao ler localizações pendentes: ${e.message}")
            }
            
            // Adicionar a nova localização ao final (será a última)
            val allLocations = pendingLocations.toMutableList()
            allLocations.add(Pair(location, timestamp))
            
            // Construir array de localizações no formato correto
            val locationsArray = org.json.JSONArray()
            for ((loc, ts) in allLocations) {
                val locObj = JSONObject().apply {
                    put("lat", loc.latitude) // Latitude completa
                    put("lng", loc.longitude) // Longitude completa
                    put("acc", loc.accuracy)
                    put("ts", ts)
                }
                locationsArray.put(locObj)
            }
            
            // Criar payload de batch exatamente como especificado
            val batchPayload = JSONObject().apply {
                put("device_id", deviceId)
                put("device_model", deviceModel)
                put("locations", locationsArray)
            }
            
            // Sempre usar endpoint de batch fixo
            val batchUrl = "https://intranet.consultomaq.net/api/location/log/batch"
            
            Log.i(TAG, "[API] URL: $batchUrl")
            Log.i(TAG, "[API] Quantidade: ${allLocations.size} localizações")
            Log.i(TAG, "[API] Payload: ${batchPayload.toString()}")
            
            val requestBody = batchPayload.toString().toRequestBody("application/json".toMediaType())
            val request = Request.Builder()
                .url(batchUrl)
                .post(requestBody)
                .addHeader("Content-Type", "application/json")
                .build()
            
            // Fazer cópia para remover depois
            val pendingCountBeforeSend = pendingLocations.size
            
            httpClient.newCall(request).enqueue(object : Callback {
                override fun onFailure(call: Call, e: IOException) {
                    Log.e(TAG, "[API] ❌ FALHA na requisição HTTP")
                    Log.e(TAG, "[API] Erro: ${e.message}")
                    Log.e(TAG, "[API] Salvando ${allLocations.size} localizações para retry")
                    // Salvar localmente para retry (todas, incluindo a nova)
                    for ((loc, ts) in allLocations) {
                        saveLocationLocally(loc, ts)
                    }
                    Log.i(TAG, "[API] ========================================")
                }
                
                override fun onResponse(call: Call, response: Response) {
                    try {
                        val responseBody = response.body?.string()
                        Log.i(TAG, "[API] Resposta recebida:")
                        Log.i(TAG, "[API]   Status Code: ${response.code}")
                        Log.i(TAG, "[API]   Response Body: $responseBody")
                        
                        if (response.isSuccessful) {
                            var processedCount = allLocations.size
                            
                            // Tentar ler quantos foram processados da resposta
                            if (responseBody != null && responseBody.isNotEmpty()) {
                                try {
                                    val jsonResponse = JSONObject(responseBody)
                                    Log.d(TAG, "[API] JSON resposta: $jsonResponse")
                                    
                                    // Verificar formato: {"success":true,"data":{"processed":2,"total":2,"duplicates":0,"errors":0}}
                                    val data = jsonResponse.optJSONObject("data")
                                    if (data != null) {
                                        processedCount = data.optInt("processed", allLocations.size)
                                        val total = data.optInt("total", allLocations.size)
                                        val duplicates = data.optInt("duplicates", 0)
                                        val errors = data.optInt("errors", 0)
                                        Log.i(TAG, "[API] Total: $total, Processadas: $processedCount, Duplicatas: $duplicates, Erros: $errors")
                                    } else if (jsonResponse.has("processed")) {
                                        // Formato alternativo
                                        processedCount = jsonResponse.optInt("processed", allLocations.size)
                                    }
                                } catch (e: Exception) {
                                    Log.w(TAG, "[API] Erro ao parsear resposta: ${e.message}")
                                }
                            }
                            
                            if (processedCount > 0) {
                                successfulSendsCount += processedCount
                                
                                // Remover localizações pendentes que foram processadas
                                // Assumimos que foram processadas as primeiras 'processedCount' localizações
                                val pendingProcessed = minOf(processedCount, pendingCountBeforeSend)
                                if (pendingProcessed > 0) {
                                    removeProcessedLocations(pendingProcessed)
                                }
                                
                                // SEMPRE salvar a última localização que foi processada
                                // A última processada está no índice processedCount - 1 (0-based)
                                val lastProcessedIndex = processedCount - 1
                                if (lastProcessedIndex >= 0 && lastProcessedIndex < allLocations.size) {
                                    val (lastProcessedLocation, lastProcessedTimestamp) = allLocations[lastProcessedIndex]
                                    saveLastLocation(lastProcessedLocation, lastProcessedTimestamp)
                                    
                                    // Atualizar notificação com a última localização enviada com sucesso
                                    val notificationText = "Lat: ${lastProcessedLocation.latitude}, Lng: ${lastProcessedLocation.longitude}"
                                    updateNotification(notificationText)
                                    
                                    Log.i(TAG, "[API] ✅ Última localização processada salva: Lat=${lastProcessedLocation.latitude}, Lng=${lastProcessedLocation.longitude}")
                                }
                                
                                // Se processou menos que o total enviado, as não processadas já estão na fila
                                val remainingUnprocessed = allLocations.size - processedCount
                                if (remainingUnprocessed > 0) {
                                    // Nova localização não foi processada, salvar para retry
                                    saveLocationLocally(location, timestamp)
                                }
                                
                                // Salvar contador no SharedPreferences
                                prefs.edit().putInt("flutter.successful_sends_count", successfulSendsCount).apply()
                                prefs.edit().putLong("flutter.last_successful_send_time", System.currentTimeMillis()).apply()
                                
                                Log.i(TAG, "[API] ✅ SUCESSO! ${processedCount}/${allLocations.size} localizações processadas")
                                Log.i(TAG, "[API] Total de envios: $successfulSendsCount")
                            } else {
                                Log.w(TAG, "[API] ⚠️ Nenhuma localização processada (processedCount=0)")
                                // Salvar todas para retry (pendentes já estão na fila, só precisa salvar a nova)
                                saveLocationLocally(location, timestamp)
                            }
                        } else {
                            Log.e(TAG, "[API] ❌ ERRO HTTP ${response.code}")
                            Log.e(TAG, "[API] Response: $responseBody")
                            // Salvar todas para retry
                            for ((loc, ts) in allLocations) {
                                saveLocationLocally(loc, ts)
                            }
                        }
                    } catch (e: Exception) {
                        Log.e(TAG, "[API] Erro ao processar resposta: ${e.message}", e)
                        // Salvar todas para retry
                        for ((loc, ts) in allLocations) {
                            saveLocationLocally(loc, ts)
                        }
                    } finally {
                        response.close()
                        Log.i(TAG, "[API] ========================================")
                    }
                }
            })
            
        } catch (e: Exception) {
            Log.e(TAG, "[API] Erro ao criar batch: ${e.message}", e)
            saveLocationLocally(location, timestamp)
        }
    }
    
    private fun handleLocationUpdate(location: Location) {
        try {
            lastLocation = location
            val timestamp = System.currentTimeMillis()
            
            Log.i(TAG, "[LOCATION] ========================================")
            Log.i(TAG, "[LOCATION] Nova localização recebida:")
            Log.i(TAG, "[LOCATION]   lat=${location.latitude}, lng=${location.longitude}")
            Log.i(TAG, "[LOCATION]   accuracy=${location.accuracy}m")
            Log.i(TAG, "[LOCATION]   timestamp=${timestamp}")
            Log.i(TAG, "[LOCATION]   apiUrl=${if (apiUrl.isEmpty()) "VAZIO!" else apiUrl}")
            
            // Se é a primeira localização, atualizar notificação para remover "Iniciando..."
            val isFirstLocation = !hasReceivedFirstLocation
            hasReceivedFirstLocation = true
            
            // Atualizar notificação temporariamente (será atualizada novamente após sucesso da API)
            val notificationText = "Lat: ${location.latitude}, Lng: ${location.longitude}"
            updateNotification(notificationText)
            
            if (isFirstLocation) {
                Log.i(TAG, "[LOCATION] ✅ Primeira localização recebida - notificação atualizada")
            }
            
            // Verificar se deve enviar (filtro de duplicatas)
            val shouldSend = shouldSendLocation(location, timestamp)
            Log.i(TAG, "[LOCATION] shouldSendLocation: $shouldSend")
            Log.i(TAG, "[LOCATION]   lastSentLocation: ${if (lastSentLocation == null) "null" else "existe"}")
            Log.i(TAG, "[LOCATION]   lastSentTimestamp: $lastSentTimestamp")
            
            if (shouldSend) {
                // Enviar imediatamente via batch (pode incluir pendentes também)
                // A última localização será salva apenas após sucesso da API
                sendLocationToApi(location, timestamp)
                lastSentLocation = location
                lastSentTimestamp = timestamp
            } else {
                Log.w(TAG, "[LOCATION] ⚠️ DECISÃO: NÃO ENVIAR (filtro cliente bloqueou)")
            }
            
            Log.i(TAG, "[LOCATION] ========================================")
            
        } catch (e: Exception) {
            Log.e(TAG, "[SERVICE] Erro ao processar localização: ${e.message}", e)
            saveLastError("Erro ao processar localização", e.toString())
        }
    }
    
    /**
     * Verifica se deve enviar localização (filtro de duplicatas no cliente)
     * IMPORTANTE: A API aceita localizações a cada 10 minutos SEMPRE (mesmo mesma posição)
     * O filtro só bloqueia envios muito próximos no tempo (< 30s) E espaço (< 10m)
     */
    private fun shouldSendLocation(location: Location, timestamp: Long): Boolean {
        // Primeira localização SEMPRE envia (quando inicia rastreamento)
        if (lastSentLocation == null || lastSentTimestamp == 0L) {
            Log.i(TAG, "[FILTER] Primeira localização - SEMPRE envia")
            return true
        }
        
        val timeDiff = (timestamp - lastSentTimestamp) / 1000 // Diferença em segundos
        Log.d(TAG, "[FILTER] timeDiff: ${timeDiff}s desde último envio")
        
        // Se passou mais de 5 minutos, SEMPRE envia (API faz UPDATE, não rejeita)
        // Isso garante que localizações a cada 10 minutos sempre sejam enviadas
        val minIntervalForUpdate = 300 // 5 minutos
        if (timeDiff >= minIntervalForUpdate) {
            Log.i(TAG, "[FILTER] ✅ Enviando: passou ${timeDiff}s (>= ${minIntervalForUpdate}s) - API fará UPDATE se necessário")
            return true
        }
        
        // Não envia se muito próximo no tempo (< 30s)
        if (timeDiff < 30) {
            Log.d(TAG, "[FILTER] ❌ Ignorado: muito próximo no tempo (${timeDiff}s < 30s)")
            return false
        }
        
        // Não envia se muito próximo no espaço (< 10m) E tempo (< 5 min)
        // Se passou 5 min, envia mesmo parado (API fará UPDATE)
        val distance = calculateDistance(
            lastSentLocation!!.latitude, lastSentLocation!!.longitude,
            location.latitude, location.longitude
        )
        if (distance < 10.0 && timeDiff < minIntervalForUpdate) {
            Log.d(TAG, "[FILTER] ❌ Ignorado: muito próximo no espaço (${String.format("%.1f", distance)}m) e tempo (${timeDiff}s < ${minIntervalForUpdate}s)")
            return false
        }
        
        Log.i(TAG, "[FILTER] ✅ Enviando: passou filtros (timeDiff: ${timeDiff}s, distance: ${String.format("%.1f", distance)}m)")
        return true
    }
    
    /**
     * Calcula distância entre duas coordenadas (Haversine)
     * Retorna distância em metros
     */
    private fun calculateDistance(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
        val earthRadius = 6371000.0 // metros
        val dLat = Math.toRadians(lat2 - lat1)
        val dLon = Math.toRadians(lon2 - lon1)
        val a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
                Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2)) *
                Math.sin(dLon / 2) * Math.sin(dLon / 2)
        val c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
        return earthRadius * c
    }
    
    /**
     * Salva última localização no SharedPreferences para o Flutter UI ler
     * IMPORTANTE: Salva como String para garantir compatibilidade entre Kotlin e Flutter
     * Usa commit() para garantir persistência imediata
     */
    private fun saveLastLocation(location: Location, timestamp: Long) {
        try {
            val dateFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
                timeZone = TimeZone.getTimeZone("UTC")
            }
            val timestampStr = dateFormat.format(Date(timestamp))
            
            // Usar commit() para garantir persistência imediata (não assíncrono como apply())
            val editor = prefs.edit()
            editor.putString("flutter.last_latitude", location.latitude.toString())
            editor.putString("flutter.last_longitude", location.longitude.toString())
            editor.putString("flutter.last_accuracy", location.accuracy.toString())
            editor.putLong("flutter.last_location_timestamp", timestamp)
            editor.putString("flutter.last_location_timestamp_str", timestampStr)
            if (location.hasSpeed()) {
                editor.putString("flutter.last_speed", location.speed.toString())
            }
            
            val success = editor.commit()
            
            if (success) {
                Log.i(TAG, "[SAVE] ✅ Última localização salva COM SUCESSO: Lat=${location.latitude}, Lng=${location.longitude}, Timestamp=$timestamp")
                
                // Verificar se foi salvo corretamente (debug)
                val savedLat = prefs.getString("flutter.last_latitude", null)
                val savedLng = prefs.getString("flutter.last_longitude", null)
                Log.d(TAG, "[SAVE] Verificação: savedLat=$savedLat, savedLng=$savedLng")
            } else {
                Log.e(TAG, "[SAVE] ❌ ERRO: commit() retornou false - dados NÃO foram salvos!")
            }
        } catch (e: Exception) {
            Log.e(TAG, "[SAVE] ❌ Erro ao salvar última localização: ${e.message}", e)
        }
    }
    
    
    private fun saveLocationLocally(location: Location, timestamp: Long) {
        try {
            // Salvar no SharedPreferences para retry posterior
            val locationsJson = prefs.getString("pending_locations", "[]") ?: "[]"
            val locationsArray = org.json.JSONArray(locationsJson)
            
            val locationObj = JSONObject().apply {
                put("lat", location.latitude) // Latitude completa
                put("lng", location.longitude) // Longitude completa
                put("acc", location.accuracy)
                put("ts", timestamp)
            }
            
            locationsArray.put(locationObj)
            
            // Limitar fila a 1000 itens (remover mais antigos se exceder)
            if (locationsArray.length() > 1000) {
                val newArray = org.json.JSONArray()
                // Manter apenas os últimos 1000
                for (i in locationsArray.length() - 1000 until locationsArray.length()) {
                    newArray.put(locationsArray.get(i))
                }
                prefs.edit().putString("pending_locations", newArray.toString()).apply()
                Log.w(TAG, "[SAVE] Fila limitada a 1000 itens (removidos itens antigos)")
            } else {
                prefs.edit().putString("pending_locations", locationsArray.toString()).apply()
            }
            
            Log.i(TAG, "[SAVE] Localização salva localmente para retry (total: ${locationsArray.length()})")
        } catch (e: Exception) {
            Log.e(TAG, "[SAVE] Erro ao salvar localmente: ${e.message}", e)
        }
    }
    
    /**
     * Remove localizações processadas da fila (primeiras N localizações mais antigas)
     */
    private fun removeProcessedLocations(count: Int) {
        try {
            val locationsJson = prefs.getString("pending_locations", "[]") ?: "[]"
            if (locationsJson == "[]" || locationsJson.isEmpty()) {
                return
            }
            
            val locationsArray = org.json.JSONArray(locationsJson)
            if (locationsArray.length() == 0 || count <= 0) {
                return
            }
            
            // Remover as primeiras N localizações (mais antigas)
            val newArray = org.json.JSONArray()
            val removeCount = minOf(count, locationsArray.length())
            
            // Manter apenas as localizações que não foram processadas (a partir do índice 'removeCount')
            for (i in removeCount until locationsArray.length()) {
                newArray.put(locationsArray.get(i))
            }
            
            prefs.edit().putString("pending_locations", newArray.toString()).apply()
            Log.i(TAG, "[BATCH] Removidas $removeCount localizações da fila (restam ${newArray.length()})")
            
        } catch (e: Exception) {
            Log.e(TAG, "[BATCH] Erro ao remover localizações: ${e.message}", e)
        }
    }
    
    /**
     * Carrega a última localização salva e atualiza a notificação
     * Chamado quando o serviço inicia para mostrar a última localização enviada com sucesso
     */
    private fun loadAndDisplayLastLocation() {
        try {
            // Ler como String (novo formato) ou Float (formato antigo para compatibilidade)
            var lat: Double? = null
            var lng: Double? = null
            var accuracy: Float = 0f
            
            // Tentar ler como String primeiro (formato atual)
            val latStr = prefs.getString("flutter.last_latitude", null)
            val lngStr = prefs.getString("flutter.last_longitude", null)
            val accuracyStr = prefs.getString("flutter.last_accuracy", null)
            
            if (latStr != null && lngStr != null) {
                lat = latStr.toDoubleOrNull()
                lng = lngStr.toDoubleOrNull()
                if (accuracyStr != null) {
                    accuracy = accuracyStr.toFloatOrNull() ?: 0f
                }
            } else {
                // Fallback: tentar ler como Float (formato antigo)
                lat = prefs.getFloat("flutter.last_latitude", 0f).toDouble()
                lng = prefs.getFloat("flutter.last_longitude", 0f).toDouble()
                accuracy = prefs.getFloat("flutter.last_accuracy", 0f)
            }
            
            if (lat != null && lng != null && lat != 0.0 && lng != 0.0) {
                // Criar Location dummy para usar na notificação
                val savedLocation = Location("saved")
                savedLocation.latitude = lat
                savedLocation.longitude = lng
                savedLocation.accuracy = accuracy
                
                // Atualizar variável lastLocation para manter consistência
                lastLocation = savedLocation
                
                // Atualizar notificação com a última localização salva
                val notificationText = "Lat: $lat, Lng: $lng"
                updateNotification(notificationText)
                
                Log.i(TAG, "[SERVICE] ✅ Última localização carregada: Lat=$lat, Lng=$lng")
            } else {
                Log.d(TAG, "[SERVICE] Nenhuma última localização salva encontrada (lat=$lat, lng=$lng)")
            }
        } catch (e: Exception) {
            Log.w(TAG, "[SERVICE] Erro ao carregar última localização: ${e.message}", e)
        }
    }
    
    private fun saveLastError(title: String, message: String) {
        try {
            prefs.edit().apply {
                putString("last_native_error_title", title)
                putString("last_native_error_message", message)
                putLong("last_native_error_timestamp", System.currentTimeMillis())
                apply()
            }
        } catch (e: Exception) {
            Log.e(TAG, "[ERROR] Erro ao salvar erro: ${e.message}", e)
        }
    }
    
    fun isTrackingRunning(): Boolean = isRunning
    
    fun getLastLocation(): Location? = lastLocation
}

