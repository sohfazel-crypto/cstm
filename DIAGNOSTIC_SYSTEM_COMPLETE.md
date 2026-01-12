# ✅ Sistema de Diagnóstico Completo - Android 14/16

## Objetivo

Capturar o erro REAL que está derrubando o app no Android 14/16, com informações completas para diagnóstico.

## Implementação Completa

### 1. DiagnosticsStore Melhorado

**Novos campos salvos:**
- ✅ `checkpoint` - Último checkpoint antes do erro
- ✅ `deviceModel` - Modelo real do dispositivo (ex: "Samsung SM-S928B")
- ✅ `stack` - Stack trace COMPLETO (sem truncar)
- ✅ `androidSdk` - Versão do Android (SDK + release)
- ✅ `timestamp` - Sempre gerado com `toIso8601String()` (NUNCA parseado)

**Nova função:**
```dart
static Future<String> generateDiagnosticReport()
```
Gera relatório completo formatado para copiar.

### 2. main.dart - Captura Global Real

**3 ganchos implementados:**

#### FlutterError.onError
```dart
FlutterError.onError = (FlutterErrorDetails details) {
  final errorMsg = details.exception.toString();
  final stackTrace = details.stack?.toString() ?? 'No stack trace';
  
  // Logar stack completo
  print('[MAIN] Stack completo:');
  print(stackTrace);
  
  // Salvar no diagnóstico
  _handleError('FlutterError', errorMsg, stackTrace, source: 'flutter_error');
};
```

#### PlatformDispatcher.instance.onError
```dart
PlatformDispatcher.instance.onError = (error, stack) {
  final errorMsg = error.toString();
  final stackTrace = stack.toString();
  
  // Logar stack completo
  print('[MAIN] Stack completo:');
  print(stackTrace);
  
  // Salvar no diagnóstico
  _handleError('PlatformDispatcher Error', errorMsg, stackTrace, source: 'platform_dispatcher');
  return true;
};
```

#### runZonedGuarded Handler
```dart
runZonedGuarded(() async {
  // ...
}, (error, stack) async {
  final errorMsg = error.toString();
  final stackTrace = stack.toString();
  
  // Logar stack completo
  print('[MAIN] Stack completo:');
  print(stackTrace);
  
  // Salvar no diagnóstico
  await _handleError('Unhandled Exception', errorMsg, stackTrace, source: 'runZonedGuarded');
});
```

**Importante:**
- Todos salvam stack COMPLETO (sem truncar)
- Todos salvam checkpoint atual
- Todos salvam deviceModel e androidSdk
- Timestamps sempre gerados (nunca parseados)

### 3. Checkpoints Detalhados no Fluxo

**initializeLocationService():**
- `START: before configure`
- `START: configuring service`
- `START: after configure`
- `START: FAILED - configure: <erro>` (se falhar)

**startLocationService():**
- `START: before startService`
- `START: after startService`
- `START: service confirmed running`
- `START: service not confirmed but continuing`
- `START: service already running`
- `START: FAILED - startService: <erro>` (se falhar)
- `START: FAILED - startLocationService exception` (se exceção)

**onStart (background service):**
- `BG: FAILED - onStart fatal: <erro>` (se crashar)

### 4. UI - Diagnóstico Completo

**Card de Diagnóstico mostra:**
- ✅ Título do erro
- ✅ Mensagem completa
- ✅ Origem (source)
- ✅ Android SDK
- ✅ **Device Model** (novo)
- ✅ **Checkpoint** (novo)
- ✅ Timestamp

**Stack Trace:**
- ✅ Altura aumentada para 400px (mostra mais)
- ✅ Scrollável (SelectableText)
- ✅ Fonte monospace, tamanho 11

**Botões:**
- ✅ **"Copiar Diagnóstico Completo"** (azul, destacado)
  - Copia: título, mensagem, stack, checkpoint, deviceModel, androidSdk, timestamp
  - Formato formatado e legível
- ✅ "Copiar Stack" (só stack trace)
- ✅ "Limpar Erro"

### 5. Background Service - onStart

**Melhorias:**
- ✅ Try/catch final salva erro com stack completo
- ✅ Salva checkpoint antes de salvar erro
- ✅ Envia erro para UI via `service.invoke('error')`
- ✅ Stack completo (sem truncar)

## Como Usar

### Se o app fechar no Android 14/16:

1. **Reabrir o app**
2. **Verificar Card "🔍 Diagnóstico"**
3. **Ver informações:**
   - Último Checkpoint (onde parou)
   - Device Model
   - Android SDK
   - Erro completo
   - Stack trace completo

4. **Copiar diagnóstico:**
   - Clicar "Copiar Diagnóstico Completo"
   - Colar em qualquer lugar
   - Enviar para análise

### Exemplo de Diagnóstico Copiado:

```
=== DIAGNÓSTICO COMPLETO ===

Título: initializeLocationService failed
Mensagem: ForegroundServiceStartNotAllowedException: startForegroundService() not allowed
Origem: initialize_location_service
Checkpoint: START: after configure
Android SDK: 34 (Android 14)
Device Model: Samsung SM-S928B
Timestamp: 2025-01-15T17:34:25.123Z

=== STACK TRACE ===
ForegroundServiceStartNotAllowedException: startForegroundService() not allowed due to mAppStandby
  at android.app.ForegroundServiceStartNotAllowedException.<init>(...)
  at android.app.ContextImpl.startForegroundService(...)
  ...
[stack completo aqui]

=== FIM DO DIAGNÓSTICO ===
```

## Arquivos Modificados

1. ✅ `lib/diagnostics/diagnostics_store.dart` - Campos adicionais + generateDiagnosticReport()
2. ✅ `lib/main.dart` - Captura global melhorada (stack completo)
3. ✅ `lib/services/location_service.dart` - Checkpoints detalhados + captura de erros
4. ✅ `lib/ui/home_screen.dart` - UI melhorada (deviceModel, checkpoint, botão copiar)

## Critérios de Aceite

✅ **Stack completo** - Sem truncar, sempre completo  
✅ **Checkpoint salvo** - Indica onde parou  
✅ **Device Model** - Nome real do dispositivo  
✅ **Copiar diagnóstico** - Um clique copia tudo  
✅ **Timestamps** - Sempre gerados, nunca parseados  
✅ **Android 14/16** - Captura erros antes do app fechar  

## Próximos Passos

1. **Instalar APK no Android 14/16**
2. **Se app fechar:**
   - Reabrir app
   - Ver diagnóstico completo
   - Copiar e enviar para análise
3. **Com o erro real, aplicar correção específica**





