# 📱 RESUMO TÉCNICO - Aplicativo de Rastreamento Consultomaq

## 🎯 FUNCIONALIDADE PRINCIPAL

Aplicativo Android (Flutter + Kotlin nativo) que rastreia a localização de dispositivos em segundo plano e envia os dados para uma API REST. O app funciona como um **Foreground Service** que permanece ativo mesmo quando o app está fechado ou o celular reinicia.

---

## 🏗️ ARQUITETURA TÉCNICA

### Stack Tecnológico
- **Frontend**: Flutter (Dart)
- **Backend Nativo**: Kotlin (Android)
- **Banco de Dados Local**: SQLite (para fila offline)
- **Comunicação**: HTTP REST API (OkHttp no nativo, http package no Flutter)
- **Localização**: Google FusedLocationProviderClient (nativo Android)

### Componentes Principais

1. **LocationTrackingService** (Kotlin)
   - Serviço nativo em foreground que captura localização
   - Usa `FusedLocationProviderClient` para obter GPS
   - Envia dados diretamente para API via OkHttp

2. **OfflineQueue** (Flutter/Dart)
   - Fila SQLite para armazenar localizações quando offline
   - Retry automático quando conexão volta
   - Flush periódico (a cada 60 segundos)

3. **BootReceiver** (Kotlin)
   - Inicia automaticamente o rastreamento após reiniciar o celular
   - Configurável via flag `auto_start_on_boot`

4. **PersistentService** (Kotlin)
   - Monitora e reinicia o serviço de rastreamento se for morto
   - Especialmente útil para dispositivos MIUI/Xiaomi que matam processos agressivamente

---

## 📊 DADOS ENVIADOS PARA API

### Endpoint
```
POST https://intranet.consultomaq.net/api/location/log
```

### Headers
```
Content-Type: application/json
```

### Payload JSON (Formato Atual)

```json
{
  "lat": -23.317154,
  "lng": -51.211991,
  "accuracy": 15.5,
  "speed": 0.0,
  "device_id": "1704547200000_1234",
  "device_model": "Redmi Note 10",
  "created_at": "2024-01-08T17:57:00.000Z"
}
```

### Campos Detalhados

| Campo | Tipo | Obrigatório | Descrição | Exemplo |
|-------|------|-------------|-----------|---------|
| `lat` | `number` (double) | ✅ Sim | Latitude | `-23.317154` |
| `lng` | `number` (double) | ✅ | ✅ Sim | Longitude | `-51.211991` |
| `accuracy` | `number` (float) | ⚪ Opcional | Precisão em metros | `15.5` |
| `speed` | `number` (float) | ⚪ Opcional | Velocidade em m/s (null se não disponível) | `0.0` ou `null` |
| `device_id` | `string` | ✅ Sim | ID único do dispositivo (gerado: `timestamp_random`) | `"1704547200000_1234"` |
| `device_model` | `string` | ✅ Sim | Modelo real do dispositivo | `"Redmi Note 10"` |
| `created_at` | `string` (ISO 8601) | ✅ Sim | Timestamp UTC da captura | `"2024-01-08T17:57:00.000Z"` |

**NOTA**: O formato atual também inclui campos legados que podem ser removidos:
- `app_version`: Fixo "1.0.0" (não usado)
- `observacao`: Fixo "Localização do entregador" (não usado)

---

## ⏱️ FREQUÊNCIA E INTERVALOS

### Intervalo de Captura
- **Padrão**: 600 segundos (10 minutos)
- **Configurável**: Via parâmetro `interval_seconds`
- **Mínimo**: 30 segundos (hardcoded no código)

### Comportamento
- Captura localização a cada intervalo configurado
- Envia imediatamente para API se online
- Salva na fila offline se sem conexão
- Retry automático quando conexão volta (flush a cada 60s)

### Volume Estimado de Dados
- **Por dispositivo ativo**: ~144 requisições/dia (1 a cada 10 min)
- **Tamanho médio por requisição**: ~200-300 bytes (JSON)
- **Volume diário por dispositivo**: ~30-40 KB
- **Volume mensal por dispositivo**: ~900 KB - 1.2 MB

---

## 🔄 TRATAMENTO DE ERROS E OFFLINE

### Estratégia de Retry
1. **Tentativa imediata**: Envia assim que captura localização
2. **Fila offline**: Se falhar, salva no SQLite local
3. **Flush periódico**: Tenta enviar fila a cada 60 segundos
4. **Timeout**: 10-12 segundos por requisição

### Códigos HTTP Tratados
- **200-299**: Sucesso (remove da fila)
- **401/403**: Erro de autenticação (não retry)
- **429**: Rate limit (backoff sugerido, mas não implementado)
- **Outros**: Mantém na fila para retry

### Armazenamento Offline
- Banco SQLite local (`offline_queue.db`)
- Tabela: `location_queue`
- Campos: `id, created_at, lat, lng, accuracy, speed, device_id, sent`
- Limite: Sem limite máximo (pode crescer indefinidamente)

---

## 🚀 OTIMIZAÇÕES JÁ IMPLEMENTADAS

1. ✅ **Foreground Service**: Garante execução em background
2. ✅ **Fila offline**: Não perde dados quando sem internet
3. ✅ **Auto-start no boot**: Reinicia automaticamente após reiniciar celular
4. ✅ **PersistentService**: Monitora e reinicia serviço se morto
5. ✅ **FusedLocationProvider**: Usa API otimizada do Google para GPS
6. ✅ **Prioridade balanceada**: `PRIORITY_BALANCED_POWER_ACCURACY` para economizar bateria
7. ✅ **Timeout configurável**: Evita requisições travadas

---

## 💡 SUGESTÕES DE MELHORIA PARA API E ENVIO

### 1. **Redução de Dados Enviados**

#### Problema Atual
- Envia campos desnecessários (`app_version`, `observacao`)
- Timestamp pode ser simplificado
- `speed` pode ser opcional e omitido quando null

#### Solução Proposta
```json
{
  "lat": -23.317154,
  "lng": -51.211991,
  "acc": 15.5,
  "did": "1704547200000_1234",
  "dev": "Redmi Note 10",
  "ts": 1704737820000
}
```

**Redução**: ~200 bytes → ~120 bytes (40% menor)

**Campos abreviados**:
- `lat` → `lat` (mantém)
- `lng` → `lng` (mantém)
- `accuracy` → `acc`
- `device_id` → `did`
- `device_model` → `dev`
- `created_at` → `ts` (timestamp Unix em ms)

### 2. **Batch/Agregação de Dados**

#### Problema Atual
- Envia 1 localização por requisição
- Múltiplas requisições pequenas = overhead de HTTP

#### Solução Proposta
```json
{
  "device_id": "1704547200000_1234",
  "device_model": "Redmi Note 10",
  "locations": [
    {"lat": -23.317, "lng": -51.211, "acc": 15.5, "ts": 1704737820000},
    {"lat": -23.318, "lng": -51.212, "acc": 16.0, "ts": 1704738420000},
    {"lat": -23.319, "lng": -51.213, "acc": 14.5, "ts": 1704739020000}
  ]
}
```

**Benefícios**:
- Reduz número de requisições HTTP
- Menos overhead de conexão
- API pode processar em batch (mais eficiente)

**Implementação**:
- Agrupar localizações offline em batches de 10-20
- Enviar quando conexão volta
- Manter ordem cronológica

### 3. **Compressão de Dados**

#### Solução
- Usar `Content-Encoding: gzip` no request body
- Reduz ~70% do tamanho do JSON
- API deve descomprimir automaticamente

**Exemplo**:
```
Content-Type: application/json
Content-Encoding: gzip
```

### 4. **API Mais Robusta**

#### Melhorias Sugeridas

**a) Endpoint de Batch**
```
POST /api/location/log/batch
```
- Aceita array de localizações
- Retorna array de resultados (sucesso/falha por item)
- Permite processamento parcial

**b) Resposta Padrão**
```json
{
  "success": true,
  "received": 3,
  "processed": 3,
  "errors": []
}
```

**c) Validação e Feedback**
- Retornar quais localizações foram aceitas/rejeitadas
- Códigos de erro específicos (ex: coordenadas inválidas, device_id não encontrado)
- Rate limiting com headers `Retry-After`

**d) Autenticação**
- Adicionar header `Authorization: Bearer <token>`
- Token por dispositivo ou por usuário
- Renovação automática de token

**e) Webhook/Confirmação**
- Endpoint para confirmar recebimento: `POST /api/location/log/confirm`
- App pode verificar se dados foram processados
- Reduz retry desnecessário

### 5. **Otimizações no App**

#### a) Filtro de Localizações Duplicadas
- Não enviar se localização mudou < 10 metros
- Não enviar se timestamp muito próximo (< 30s)

#### b) Compressão no Cliente
- Comprimir JSON antes de enviar
- Reduz uso de dados móveis

#### c) Limite de Fila Offline
- Limitar fila a 1000 itens
- Remover itens mais antigos se exceder
- Evitar crescimento infinito

#### d) Backoff Exponencial
- Se API retornar 429 ou 5xx, aumentar intervalo de retry
- Evitar sobrecarregar servidor

#### e) Priorização de Envio
- Enviar localizações mais recentes primeiro
- Localizações antigas podem ser descartadas se muito antigas (> 7 dias)

---

## 📈 MÉTRICAS E MONITORAMENTO

### Dados que Seriam Úteis na API

1. **Métricas de Uso**
   - Quantidade de dispositivos ativos
   - Volume de requisições por hora/dia
   - Taxa de sucesso/falha
   - Tempo médio de processamento

2. **Alertas**
   - Dispositivo parado por muito tempo (possível problema)
   - Dispositivo enviando localizações inválidas
   - Volume anormal de requisições

3. **Dashboard**
   - Mapa em tempo real dos dispositivos
   - Histórico de trajetos
   - Status de cada dispositivo (online/offline)

---

## 🔒 SEGURANÇA E PRIVACIDADE

### Recomendações

1. **HTTPS Obrigatório**: ✅ Já implementado
2. **Autenticação**: ⚠️ Não implementado (adicionar)
3. **Validação de Dados**: API deve validar:
   - Coordenadas dentro de range válido (-90 a 90 lat, -180 a 180 lng)
   - Timestamp não muito antigo/futuro
   - device_id format válido
4. **Rate Limiting**: API deve limitar requisições por device_id
5. **Logs**: Não logar coordenadas completas (privacidade)

---

## 📝 RESUMO EXECUTIVO

### O que o App Faz
- Rastreia localização GPS a cada 10 minutos
- Envia dados para API REST em tempo real
- Armazena localmente quando offline
- Funciona em background (Foreground Service)
- Reinicia automaticamente após boot

### Volume de Dados
- **Por dispositivo**: ~144 requisições/dia, ~30-40 KB/dia
- **Formato atual**: JSON ~200-300 bytes por requisição
- **Potencial de redução**: 40-50% com otimizações sugeridas

### Principais Oportunidades de Melhoria
1. ✅ Reduzir tamanho do payload (abreviações, remover campos desnecessários)
2. ✅ Implementar batch/agregação (reduzir número de requisições)
3. ✅ Adicionar compressão gzip
4. ✅ API mais robusta (validação, autenticação, rate limiting)
5. ✅ Filtros no app (duplicatas, limites de fila)

---

## 🎯 PRÓXIMOS PASSOS SUGERIDOS

1. **Fase 1 - Redução Imediata**:
   - Remover campos desnecessários do payload
   - Abreviar nomes de campos
   - Implementar filtro de duplicatas

2. **Fase 2 - Otimização de Rede**:
   - Implementar batch/agregação
   - Adicionar compressão gzip
   - Melhorar retry com backoff

3. **Fase 3 - API Robusta**:
   - Endpoint de batch
   - Autenticação
   - Validação robusta
   - Rate limiting
   - Métricas e monitoramento

---

**Versão do App**: 1.0.12  
**Última Atualização**: Janeiro 2024  
**Plataforma**: Android (minSdk 21, targetSdk 34)


