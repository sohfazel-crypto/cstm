# ✅ Sistema de Diagnóstico e Captura de Erros

## Funcionalidades Implementadas

### 1. Diagnostics Store (`lib/diagnostics/diagnostics_store.dart`)

- ✅ `saveLastError()` - Salva erro com título, mensagem, stack, source, timestamp e versão Android
- ✅ `loadLastError()` - Carrega último erro salvo
- ✅ `clearLastError()` - Limpa erro salvo
- ✅ `hasLastError()` - Verifica se há erro salvo

**Armazena:**
- Título do erro
- Mensagem
- Stack trace completo
- Source (onde ocorreu: 'bg', 'start_service', 'flutter_error', etc)
- Timestamp ISO8601
- Versão do Android (SDK + release)

### 2. Captura Global de Erros (`lib/main.dart`)

- ✅ `runZonedGuarded` - Captura qualquer erro não tratado
- ✅ `FlutterError.onError` - Captura erros do Flutter
- ✅ `PlatformDispatcher.instance.onError` - Captura erros da plataforma
- ✅ Todos os erros são salvos automaticamente no `DiagnosticsStore`

### 3. Captura no Background Service (`lib/services/location_service.dart`)

**No `onStart`:**
- ✅ Todo o código envolvido em try-catch final
- ✅ Qualquer erro salva em `DiagnosticsStore` com source='bg'
- ✅ Envia erro para UI via `service.invoke('error', {...})`
- ✅ Nunca deixa exceção não tratada

**Antes de iniciar serviço:**
- ✅ Verifica todas as permissões (notificação, localização, GPS)
- ✅ Se faltar permissão, salva erro no diagnóstico
- ✅ Loga estado de todas as permissões com versão Android

### 4. UI de Diagnóstico (`lib/ui/home_screen.dart`)

**Card de Diagnóstico:**
- ✅ Aparece automaticamente se houver erro salvo
- ✅ Mostra título, mensagem, origem, Android version, timestamp
- ✅ Accordion expansível com stack trace completo
- ✅ Botão "Copiar Stack" - copia stack trace para clipboard
- ✅ Botão "Limpar Erro" - remove erro salvo
- ✅ Atualiza automaticamente quando recebe erro do background service

**Escuta eventos do serviço:**
- ✅ `service.on('error')` - Recebe erros em tempo real do background service
- ✅ Atualiza UI imediatamente quando erro ocorre

### 5. Logger Melhorado (`lib/utils/logger.dart`)

**Novas tags:**
- ✅ `[START]` - Logs de início de serviço
- ✅ `[PERM]` - Logs de permissões
- ✅ `[CRASH]` - Logs de erros críticos
- ✅ `[UI]` - Logs da UI

**Funcionalidades:**
- ✅ `includeAndroidVersion` - Adiciona versão Android aos logs
- ✅ Cache de versão Android (evita múltiplas chamadas)
- ✅ Timestamp em todos os logs

## Fluxo de Captura de Erros

### Erro no UI Isolate (main.dart)

1. Erro ocorre → `runZonedGuarded` captura
2. `_handleError()` é chamado
3. Erro salvo em `DiagnosticsStore`
4. Ao reabrir app, `_loadLastError()` carrega e mostra na UI

### Erro no Background Service (onStart)

1. Erro ocorre → try-catch final captura
2. Erro salvo em `DiagnosticsStore` com source='bg'
3. `service.invoke('error', {...})` envia para UI
4. UI recebe evento e atualiza card de diagnóstico imediatamente

### Erro ao Iniciar Serviço (startLocationService)

1. Verifica permissões
2. Se faltar permissão → salva erro com source='start_service'
3. Retorna `false` sem crashar
4. UI mostra erro no card de diagnóstico

## Exemplo de Erro Salvo

```json
{
  "title": "BackgroundService Error",
  "message": "PlatformException(...)",
  "stack": "#0      MethodChannel.invokeMethod\n#1      ...",
  "source": "bg",
  "timestamp": "2024-01-06T14:30:45.123Z",
  "androidVersion": "36 (Android 16)"
}
```

## Logs Esperados

### Ao Iniciar Serviço
```
[START] [INFO] [14:30:45] [Android: 36 (Android 16)] === INICIANDO SERVIÇO ===
[PERM] [INFO] [14:30:45] [Android: 36 (Android 16)] notification=true
[PERM] [INFO] [14:30:45] [Android: 36 (Android 16)] location=true (LocationPermission.always)
[PERM] [INFO] [14:30:45] [Android: 36 (Android 16)] gps=true
```

### Se Erro Ocorrer
```
[CRASH] [ERROR] [14:30:45] Erro capturado: BackgroundService Error
[CRASH] [ERROR] Exception: PlatformException(...)
[CRASH] [ERROR] Stack: #0 MethodChannel...
[DiagnosticsStore] ✅ Erro salvo: BackgroundService Error
```

## Como Usar

### Ver Último Erro

1. Abra o app
2. Se houver erro, card "Diagnóstico" aparece automaticamente
3. Clique em "Ver Detalhes" para ver stack trace completo
4. Use "Copiar Stack" para copiar para clipboard

### Limpar Erro

1. No card de diagnóstico, clique em "Limpar Erro"
2. Erro é removido do armazenamento
3. Card desaparece da UI

### Debug

```bash
# Ver todos os logs de diagnóstico
adb logcat | grep -E "\[(CRASH|START|PERM|DiagnosticsStore)\]"

# Ver apenas erros
adb logcat | grep -E "\[CRASH\] \[ERROR\]"
```

## Critérios de Aceite

✅ **Android 14/16:**
- Ao "fechar" o app, ao reabrir mostra "Último erro" com mensagem e stack
- Se erro ocorrer com app aberto, aparece imediatamente no Card Diagnóstico

✅ **Android 12:**
- Continua funcionando normalmente
- Sistema de diagnóstico não interfere no funcionamento

✅ **Persistência:**
- Erro persiste mesmo após reiniciar app
- Erro persiste mesmo após reiniciar celular

✅ **Não Crasha:**
- Nenhum erro faz o app crashar
- Todos os erros são capturados e salvos

## Arquivos Criados/Modificados

1. ✅ `lib/diagnostics/diagnostics_store.dart` - **NOVO**
2. ✅ `lib/main.dart` - Captura global de erros
3. ✅ `lib/services/location_service.dart` - Captura no background service
4. ✅ `lib/ui/home_screen.dart` - UI de diagnóstico
5. ✅ `lib/utils/logger.dart` - Tags START e PERM, versão Android

## Importante

- **Nenhum erro fica "silencioso"** - todos são capturados e salvos
- **Erro persiste** mesmo após app/celular reiniciar
- **UI atualiza automaticamente** quando erro ocorre
- **Stack trace completo** disponível para debug
- **Versão Android** incluída em todos os logs importantes





