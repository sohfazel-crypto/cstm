import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../storage/offline_queue.dart';
import '../utils/logger.dart';

/// URL da API
const String apiUrl = 'https://intranet.consultomaq.net/api/location/log';
const String apiBatchUrl = 'https://intranet.consultomaq.net/api/location/log/batch';

/// Timeout para requisições HTTP
const Duration httpTimeout = Duration(seconds: 12);

/// Cliente HTTP para envio de localização
class ApiClient {
  /// Envia localização para a API (formato compacto)
  /// Retorna true se enviado com sucesso, false caso contrário
  /// NUNCA lança exceção - sempre retorna false em caso de erro
  static Future<bool> sendLocation(LocationPayload payload) async {
    try {
      // Usar formato compacto: lat, lng, acc, ts
      final compactPayload = payload.toJson();
      
      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(compactPayload),
          )
          .timeout(httpTimeout);

      // Sucesso: status 200-299 (pode ser duplicata, mas ainda é sucesso)
      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Verificar se é duplicata (API retorna duplicate: true)
        bool isDuplicate = false;
        try {
          final responseData = jsonDecode(response.body) as Map<String, dynamic>?;
          if (responseData != null && responseData.containsKey('duplicate')) {
            isDuplicate = responseData['duplicate'] as bool? ?? false;
          }
        } catch (e) {
          // Ignorar erro de parsing
        }
        
        if (isDuplicate) {
          AppLogger.info(AppLogger.tagAPI, 'Enviado (duplicata ignorada): lat=${payload.lat}, lng=${payload.lng}');
        } else {
          AppLogger.success(AppLogger.tagAPI, 'Enviado: lat=${payload.lat}, lng=${payload.lng}');
        }
        return true;
      }

      // Erro de autenticação/autorização
      if (response.statusCode == 401 || response.statusCode == 403) {
        AppLogger.warning(AppLogger.tagAPI, 'Erro de autenticação: ${response.statusCode}');
        return false;
      }

      // Rate limit (429)
      if (response.statusCode == 429) {
        AppLogger.warning(AppLogger.tagAPI, 'Rate limit (429) - aplicar backoff');
        return false;
      }

      // Outros erros HTTP
      AppLogger.warning(AppLogger.tagAPI, 'Erro HTTP: ${response.statusCode}');
      return false;
    } on TimeoutException catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Timeout (sem internet/servidor lento)');
      return false;
    } on http.ClientException catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Sem conexão: ${e.message}');
      return false;
    } on SocketException catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Sem internet (socket)');
      return false;
    } catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Erro: ${e.toString().substring(0, e.toString().length > 50 ? 50 : e.toString().length)}');
      return false;
    }
  }

  /// Envia múltiplas localizações em batch usando endpoint /batch
  /// Retorna número de localizações processadas com sucesso
  static Future<int> sendBatch(List<LocationPayload> payloads) async {
    if (payloads.isEmpty) return 0;
    
    try {
      // Limitar batch a 20 localizações por vez
      final batch = payloads.take(20).toList();
      
      // Obter device_id e device_model do primeiro payload (todos devem ter o mesmo)
      final deviceId = batch.first.deviceId;
      final deviceModel = batch.first.deviceModel;
      
      // Criar payload de batch no formato compacto
      final batchPayload = {
        'device_id': deviceId,
        'device_model': deviceModel,
        'locations': batch.map((p) => p.toBatchJson()).toList(),
      };
      
      final response = await http
          .post(
            Uri.parse(apiBatchUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(batchPayload),
          )
          .timeout(httpTimeout);
      
      // Sucesso: status 200-299
      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Tentar ler quantos foram processados da resposta
        int processed = batch.length;
        try {
          final responseData = jsonDecode(response.body) as Map<String, dynamic>;
          AppLogger.info(AppLogger.tagAPI, 'Resposta batch: $responseData');
          
          // Verificar se tem campo "data"
          final data = responseData['data'] as Map<String, dynamic>?;
          if (data != null && data.containsKey('processed')) {
            processed = data['processed'] as int;
            AppLogger.info(AppLogger.tagAPI, 'Processadas (data.processed): $processed');
          } else if (responseData.containsKey('processed')) {
            // Formato alternativo: processed direto no root
            processed = responseData['processed'] as int? ?? batch.length;
            AppLogger.info(AppLogger.tagAPI, 'Processadas (root.processed): $processed');
          } else {
            // Se não tem processed, assume que processou tudo se success=true
            if (responseData['success'] == true) {
              processed = batch.length;
              AppLogger.info(AppLogger.tagAPI, 'Processadas (assumindo todas): $processed');
            }
          }
        } catch (e) {
          AppLogger.warning(AppLogger.tagAPI, 'Erro ao parsear resposta batch: $e');
          // Se deu sucesso mas não conseguiu parsear, assume que processou tudo
          processed = batch.length;
        }
        
        AppLogger.success(AppLogger.tagAPI, 'Batch enviado: ${batch.length} localizações, $processed processadas');
        return processed;
      }
      
      // Erro de autenticação/autorização
      if (response.statusCode == 401 || response.statusCode == 403) {
        AppLogger.warning(AppLogger.tagAPI, 'Erro de autenticação no batch: ${response.statusCode}');
        return 0;
      }
      
      // Rate limit (429)
      if (response.statusCode == 429) {
        AppLogger.warning(AppLogger.tagAPI, 'Rate limit (429) no batch - aplicar backoff');
        return 0;
      }
      
      // Outros erros HTTP
      AppLogger.warning(AppLogger.tagAPI, 'Erro HTTP no batch: ${response.statusCode}');
      return 0;
      
    } on TimeoutException catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Timeout no batch (sem internet/servidor lento)');
      return 0;
    } on http.ClientException catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Sem conexão no batch: ${e.message}');
      return 0;
    } on SocketException catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Sem internet no batch (socket)');
      return 0;
    } catch (e) {
      AppLogger.warning(AppLogger.tagAPI, 'Erro no batch: ${e.toString().substring(0, e.toString().length > 50 ? 50 : e.toString().length)}');
      return 0;
    }
  }
}

