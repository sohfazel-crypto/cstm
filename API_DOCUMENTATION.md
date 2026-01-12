# 📡 Documentação da API - Tracker Consultomaq

## Endpoint

```
POST https://intranet.consultomaq.net/api/location/log
```

## Headers

```
Content-Type: application/json
```

## Body (JSON)

### Formato Completo

```json
{
  "latitude": -23.186452,
  "longitude": -46.884216,
  "device_id": "1704547200000_1234",
  "device_model": "Android Device",
  "app_version": "1.0.0",
  "observacao": "Localização do entregador"
}
```

### Campos

| Campo | Tipo | Obrigatório | Descrição | Exemplo |
|-------|------|-------------|-----------|---------|
| `latitude` | `number` (double) | ✅ Sim | Latitude da localização | `-23.186452` |
| `longitude` | `number` (double) | ✅ Sim | Longitude da localização | `-46.884216` |
| `device_id` | `string` | ✅ Sim | ID único do dispositivo (gerado automaticamente) | `"1704547200000_1234"` |
| `device_model` | `string` | ❌ Não | Modelo do dispositivo (atualmente fixo) | `"Android Device"` |
| `app_version` | `string` | ❌ Não | Versão do app (atualmente fixo) | `"1.0.0"` |
| `observacao` | `string` | ❌ Não | Observação fixa | `"Localização do entregador"` |

## Exemplo de Requisição

### cURL

```bash
curl -X POST https://intranet.consultomaq.net/api/location/log \
  -H "Content-Type: application/json" \
  -d '{
    "latitude": -23.186452,
    "longitude": -46.884216,
    "device_id": "1704547200000_1234",
    "device_model": "Android Device",
    "app_version": "1.0.0",
    "observacao": "Localização do entregador"
  }'
```

### JavaScript (fetch)

```javascript
fetch('https://intranet.consultomaq.net/api/location/log', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({
    latitude: -23.186452,
    longitude: -46.884216,
    device_id: '1704547200000_1234',
    device_model: 'Android Device',
    app_version: '1.0.0',
    observacao: 'Localização do entregador'
  })
})
.then(response => response.json())
.then(data => console.log(data))
.catch(error => console.error('Error:', error));
```

### Python (requests)

```python
import requests

url = 'https://intranet.consultomaq.net/api/location/log'
headers = {'Content-Type': 'application/json'}
data = {
    'latitude': -23.186452,
    'longitude': -46.884216,
    'device_id': '1704547200000_1234',
    'device_model': 'Android Device',
    'app_version': '1.0.0',
    'observacao': 'Localização do entregador'
}

response = requests.post(url, json=data, headers=headers)
print(response.status_code)
print(response.json())
```

### PHP

```php
<?php
$url = 'https://intranet.consultomaq.net/api/location/log';
$data = [
    'latitude' => -23.186452,
    'longitude' => -46.884216,
    'device_id' => '1704547200000_1234',
    'device_model' => 'Android Device',
    'app_version' => '1.0.0',
    'observacao' => 'Localização do entregador'
];

$options = [
    'http' => [
        'header' => "Content-Type: application/json\r\n",
        'method' => 'POST',
        'content' => json_encode($data)
    ]
];

$context = stream_context_create($options);
$result = file_get_contents($url, false, $context);
echo $result;
?>
```

## Respostas Esperadas

### Sucesso (200-299)

```json
{
  "status": "success",
  "message": "Localização registrada com sucesso"
}
```

### Erro de Validação (400)

```json
{
  "error": "Dados inválidos",
  "message": "latitude e longitude são obrigatórios"
}
```

### Erro de Autenticação (401/403)

```json
{
  "error": "Unauthorized",
  "message": "Token inválido ou expirado"
}
```

### Rate Limit (429)

```json
{
  "error": "Too Many Requests",
  "message": "Muitas requisições. Tente novamente em 60 segundos"
}
```

### Erro do Servidor (500)

```json
{
  "error": "Internal Server Error",
  "message": "Erro interno do servidor"
}
```

## Comportamento do App

### Intervalo de Envio

- **Captura**: A cada **10 minutos** (600 segundos)
- **Envio**: Imediato se houver internet, caso contrário salva na fila

### Fila Offline

- Se **sem internet**: Salva localmente no SQLite
- Se **voltar internet**: Reenvia automaticamente todas as pendências
- **Flush automático**: A cada 1 minuto tenta enviar pendências

### Device ID

- Gerado automaticamente na primeira execução
- Formato: `{timestamp}_{random}`
- Exemplo: `1704547200000_1234`
- Persistido no SharedPreferences
- **Único por instalação do app**

## Timeout

- **Timeout da requisição**: 12 segundos
- Se timeout: salva na fila offline para reenvio posterior

## Logs do App

Para verificar se está enviando corretamente:

```bash
adb logcat | grep -E "(ApiClient|BG|FLUSH)"
```

### Logs Esperados

**Envio bem-sucedido:**
```
[ApiClient] ✅ Enviado: lat=-23.186452, lng=-46.884216
[BG] sent ok: lat=-23.186452, lng=-46.884216
```

**Sem internet (salvando na fila):**
```
[BG] enqueue offline (sem internet) id=1 pending=1
```

**Reenvio da fila:**
```
[FLUSH] Iniciando envio de 5 pendências...
[FLUSH] ✅ Enviados 5/5
[FLUSH] ✅ Fila vazia
```

## Observações Importantes

1. **Não requer autenticação** (por enquanto)
2. **Aceita qualquer device_id** (gerado pelo app)
3. **Campos opcionais** podem ser omitidos ou ter valores padrão
4. **Rate limiting**: Se receber 429, o app aguarda antes de tentar novamente
5. **Ordem de envio**: Pendências são enviadas em ordem (FIFO - First In First Out)

## Estrutura do Banco de Dados (Fila Offline)

O app usa SQLite para armazenar pendências:

```sql
CREATE TABLE location_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at TEXT NOT NULL,
  lat REAL NOT NULL,
  lng REAL NOT NULL,
  accuracy REAL,
  speed REAL,
  device_id TEXT NOT NULL,
  sent INTEGER DEFAULT 0
);
```

## Testando a API

### 1. Teste Manual (Postman/Insomnia)

1. Método: `POST`
2. URL: `https://intranet.consultomaq.net/api/location/log`
3. Headers: `Content-Type: application/json`
4. Body:
```json
{
  "latitude": -23.186452,
  "longitude": -46.884216,
  "device_id": "test_123",
  "observacao": "Teste manual"
}
```

### 2. Teste com App

1. Instale o app no dispositivo
2. Inicie o rastreamento
3. Aguarde 10 minutos (ou force captura)
4. Verifique logs: `adb logcat | grep ApiClient`
5. Verifique se chegou na API (logs do servidor)

### 3. Teste Offline

1. Inicie rastreamento
2. Desligue WiFi e dados
3. Aguarde algumas capturas
4. Verifique contador de "Pendentes" na UI
5. Reative internet
6. Aguarde 1-2 minutos
7. Verifique que pendências foram enviadas

## Suporte

Para dúvidas ou problemas:
- Verifique logs: `adb logcat | grep -E "(ApiClient|BG|FLUSH|BOOT)"`
- Verifique conectividade do dispositivo
- Verifique se API está acessível
- Verifique logs do servidor





