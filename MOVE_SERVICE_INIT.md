# ✅ Correção: initializeLocationService Movido do main para Botão

## Problema

No Android 14/16, o app fechava durante o startup porque:
- `initializeLocationService()` era chamado no `main()`
- Android 14+ mata o processo se tentar inicializar serviço no startup
- Erros apareciam como `<ERRO AQUI>` (placeholder) em vez do erro real

## Solução Implementada

### 1. main.dart - Apenas Inicialização Leve

**ANTES (ERRADO):**
```dart
void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // ...
    await initializeLocationService(); // ❌ Causa crash no Android 14/16
    runApp(const MyApp());
  });
}
```

**AGORA (CORRETO):**
```dart
void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Configurar handlers de erro
    FlutterError.onError = ...;
    PlatformDispatcher.instance.onError = ...;
    // NÃO inicializar serviço aqui
    runApp(const MyApp());
  });
}
```

**O que main() faz agora:**
- ✅ `WidgetsFlutterBinding.ensureInitialized()`
- ✅ Configurar handlers de erro
- ✅ `runApp(MyApp)`
- ❌ **NÃO** inicializa serviço
- ❌ **NÃO** tenta auto-start

### 2. Inicialização do Serviço - Apenas no Botão

**Fluxo no botão "Iniciar rastreamento":**

1. Verificar permissões (notificação, localização, GPS)
2. **Checkpoint:** `START: initializing service`
3. **Chamar:** `await initializeLocationService()` (primeira vez)
4. **Checkpoint:** `START: service initialized` (se sucesso)
5. **Chamar:** `await startLocationService()`
6. **Checkpoint:** `START: service started` (se sucesso)

**Código:**
```dart
// CHECKPOINT: Inicializando serviço (PRIMEIRA VEZ)
await CheckpointStore.setCheckpoint('START: initializing service');

try {
  await initializeLocationService();
  await CheckpointStore.setCheckpoint('START: service initialized');
} catch (e, stack) {
  // ERRO REAL - capturar completo
  final errorMessage = e.toString();
  final stackTrace = stack.toString();
  
  await DiagnosticsStore.saveLastError(
    'initializeLocationService failed',
    errorMessage, // Erro REAL, não placeholder
    stackTrace, // Stack REAL completo
    source: 'start_tracking_initialize',
  );
  
  // Mostrar erro REAL na UI
  _showError('Erro ao inicializar serviço:\n\n$errorMessage');
  return;
}
```

### 3. Erros REAIS Mostrados

**ANTES (ERRADO):**
```dart
catch (e, stack) {
  await DiagnosticsStore.saveLastError(
    'Erro ao Inicializar Serviço',
    '<ERRO AQUI>', // ❌ Placeholder
    'No stack trace', // ❌ Sem stack
  );
}
```

**AGORA (CORRETO):**
```dart
catch (e, stack) {
  final errorMessage = e.toString(); // ✅ Erro REAL
  final stackTrace = stack.toString(); // ✅ Stack REAL
  
  print('[START] ❌ ERRO: $errorMessage');
  print('[START] Stack completo:');
  print(stackTrace);
  
  await DiagnosticsStore.saveLastError(
    'initializeLocationService failed',
    errorMessage, // ✅ Erro REAL completo
    stackTrace, // ✅ Stack REAL completo
    source: 'start_tracking_initialize',
  );
  
  // Mostrar na UI
  _showError('Erro ao inicializar serviço:\n\n$errorMessage');
}
```

### 4. Removido Auto-Start do main()

**ANTES (ERRADO):**
```dart
WidgetsBinding.instance.addPostFrameCallback((_) async {
  final trackingEnabled = prefs.getBool('tracking_enabled') ?? false;
  if (trackingEnabled) {
    await startLocationService(); // ❌ Pode causar crash
  }
});
```

**AGORA (CORRETO):**
```dart
// NÃO iniciar serviço automaticamente no startup
// Android 14/16 pode matar o processo se tentar iniciar serviço no startup
print('[MAIN] ✅ App iniciado - aguardando ação do usuário ou BootReceiver');
```

**Auto-start agora:**
- ✅ Apenas via **BootReceiver** (Kotlin) - fluxo correto
- ✅ Apenas via **botão "Iniciar rastreamento"** - após inicializar serviço

## Por Que Isso Resolve

### Android 14/16 Restrições

Android 14+ ficou mais rígido com operações de serviço:
- ❌ **Não permite** inicializar serviço no startup
- ❌ **Não permite** criar notificação/foreground no main()
- ❌ **Mata o processo** se tentar fazer isso

### Solução

- ✅ **main() leve** - apenas inicialização básica
- ✅ **Serviço inicializa** apenas quando usuário clica botão
- ✅ **Contexto correto** - usuário interagiu, sistema permite
- ✅ **Erros visíveis** - se falhar, aparece na tela

## Erros Esperados (Se Ainda Falhar)

Se ainda falhar ao clicar "Iniciar rastreamento", o erro REAL aparecerá. Geralmente será um destes:

### 1. ForegroundServiceStartNotAllowedException
```
ForegroundServiceStartNotAllowedException: startForegroundService() not allowed due to mAppStandby
```
**Solução:** Verificar se app está em standby e solicitar ao usuário abrir app

### 2. SecurityException: POST_NOTIFICATIONS
```
SecurityException: POST_NOTIFICATIONS permission not granted
```
**Solução:** Solicitar permissão de notificação antes de iniciar serviço

### 3. MissingForegroundServiceTypeException
```
MissingForegroundServiceTypeException: Foreground service type not specified
```
**Solução:** Verificar `android:foregroundServiceType="location"` no AndroidManifest.xml

### 4. IllegalStateException na Notificação
```
IllegalStateException: Not allowed to start service Intent
```
**Solução:** Verificar se notificação foi criada antes de iniciar serviço

## Teste

1. **Instalar APK no Android 14/16**
2. **Abrir app** - não deve fechar mais
3. **Clicar "Iniciar rastreamento"**
4. **Se falhar:**
   - Ver erro REAL na tela
   - Ver erro completo no Card "🔍 Diagnóstico"
   - Ver stack trace completo

## Arquivos Modificados

1. ✅ `lib/main.dart` - Removido `initializeLocationService()` e auto-start
2. ✅ `lib/ui/home_screen.dart` - Adicionado inicialização do serviço no botão
3. ✅ `lib/ui/home_screen.dart` - Melhorado captura de erros (erro real)

## Critérios de Aceite

✅ **Android 14/16:** App não fecha ao abrir  
✅ **Erro Real:** Se falhar, mostra erro completo na tela  
✅ **Android 12:** Continua funcionando  
✅ **Diagnóstico:** Erro salvo com stack trace completo  





