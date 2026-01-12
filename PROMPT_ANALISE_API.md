# 🎯 PROMPT PARA ANÁLISE E MELHORIA DA API DE RASTREAMENTO

## CONTEXTO DO APLICATIVO

Aplicativo Android (Flutter + Kotlin) que rastreia localização GPS e envia para API REST. Funciona como Foreground Service em background, capturando localização a cada 10 minutos e enviando para API em tempo real. Quando offline, armazena em fila SQLite local e retry automático quando conexão volta.

---

## FORMATO ATUAL DOS DADOS ENVIADOS

**Endpoint**: `POST https://intranet.consultomaq.net/api/location/log`

**Headers**:
```
Content-Type: application/json
```

**Payload JSON**:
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

**Campos**:
- `lat` (number, obrigatório): Latitude
- `lng` (number, obrigatório): Longitude
- `accuracy` (number, opcional): Precisão em metros
- `speed` (number, opcional): Velocidade em m/s (pode ser null)
- `device_id` (string, obrigatório): ID único do dispositivo
- `device_model` (string, obrigatório): Modelo do dispositivo
- `created_at` (string ISO 8601, obrigatório): Timestamp UTC

**NOTA**: Existem campos legados não utilizados que podem ser removidos:
- `app_version`: Fixo "1.0.0"
- `observacao`: Fixo "Localização do entregador"

---

## VOLUME E FREQUÊNCIA

- **Intervalo de captura**: 10 minutos (600 segundos) - configurável
- **Requisições por dispositivo/dia**: ~144 (1 a cada 10 min)
- **Tamanho médio por requisição**: ~200-300 bytes (JSON)
- **Volume diário por dispositivo**: ~30-40 KB
- **Volume mensal por dispositivo**: ~900 KB - 1.2 MB

---

## COMPORTAMENTO ATUAL

### Envio
- Envia imediatamente quando captura localização (se online)
- Timeout de 10-12 segundos por requisição
- Se falhar, salva na fila SQLite local

### Fila Offline
- Armazena localizações quando sem conexão
- Retry automático a cada 60 segundos quando conexão volta
- Sem limite máximo de itens na fila (pode crescer indefinidamente)

### Tratamento de Erros
- **200-299**: Sucesso (remove da fila)
- **401/403**: Erro de autenticação (não retry)
- **429**: Rate limit (backoff sugerido, não implementado)
- **Outros**: Mantém na fila para retry

---

## OBJETIVOS DE MELHORIA

### 1. REDUZIR USO DE DADOS
- Minimizar tamanho do payload JSON
- Reduzir número de requisições HTTP
- Otimizar formato de dados

### 2. TORNAR API MAIS ROBUSTA
- Validação de dados recebidos
- Autenticação/autorização
- Rate limiting inteligente
- Tratamento de erros específicos
- Suporte a batch/agregação

### 3. MELHORAR EFICIÊNCIA
- Processamento em batch
- Compressão de dados
- Redução de overhead de rede

---

## PERGUNTAS PARA ANÁLISE

1. **Formato de Dados**:
   - Como podemos reduzir o tamanho do payload sem perder informação?
   - Quais campos são realmente necessários?
   - Podemos usar formato binário ou compactado?

2. **Batch/Agregação**:
   - A API pode receber múltiplas localizações em uma única requisição?
   - Qual seria o tamanho ideal de batch (10, 20, 50 itens)?
   - Como garantir ordem cronológica?

3. **Validação e Segurança**:
   - Quais validações a API deve fazer?
   - Como implementar autenticação por dispositivo?
   - Como detectar dados inválidos ou maliciosos?

4. **Performance**:
   - Como otimizar processamento de múltiplas requisições?
   - Devemos usar fila de processamento assíncrono?
   - Como lidar com picos de tráfego?

5. **Monitoramento**:
   - Quais métricas são importantes?
   - Como detectar problemas (dispositivo parado, dados inválidos)?
   - Como alertar sobre anomalias?

---

## SUGESTÕES INICIAIS

### Redução de Dados
- Abreviar nomes de campos: `accuracy` → `acc`, `device_id` → `did`, `created_at` → `ts`
- Usar timestamp Unix (ms) em vez de ISO 8601 string
- Omitir campos null/opcionais quando não disponíveis
- **Redução estimada**: ~40% do tamanho atual

### Batch/Agregação
- Endpoint: `POST /api/location/log/batch`
- Payload: Array de localizações
- Benefício: Reduz número de requisições HTTP

### Compressão
- Usar `Content-Encoding: gzip` no request body
- Redução estimada: ~70% do tamanho

### API Robusta
- Validação de coordenadas (range válido)
- Validação de timestamp (não muito antigo/futuro)
- Autenticação via token por dispositivo
- Rate limiting por device_id
- Resposta padronizada com status de cada item

---

## DADOS ADICIONAIS DISPONÍVEIS

O app também captura (mas não envia atualmente):
- `speed`: Velocidade em m/s (quando disponível)
- `accuracy`: Precisão do GPS em metros
- Timestamp preciso da captura

---

**Por favor, analise este sistema e sugira:**
1. Melhorias no formato de dados enviados
2. Otimizações na API para receber e processar dados
3. Estratégias para reduzir uso de dados móveis
4. Implementação de batch/agregação
5. Validações e segurança necessárias
6. Monitoramento e alertas recomendados


