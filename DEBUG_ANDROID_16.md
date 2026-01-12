# 🔍 Debug Android 16 - App Fecha Imediatamente

## Problema

No Android 16, o app fecha imediatamente ao abrir, sem mostrar logs ou erros na UI.

## Solução Implementada

### 1. Checkpoints MUITO CEDO no Processo

Agora o app salva checkpoints **ANTES** de qualquer inicialização:

- `MAIN: entry point` - Primeira linha do main()
- `MAIN: inside runZonedGuarded` - Dentro da zona
- `MAIN: WidgetsFlutterBinding OK` - Após inicializar binding
- `MAIN: SystemChrome OK` - Após configurar orientação
- `MAIN: error handlers OK` - Após configurar handlers
- `MAIN: before initializeLocationService` - Antes de inicializar serviço
- `MAIN: initializeLocationService OK` - Serviço inicializado
- `MAIN: before runApp` - Antes de chamar runApp
- `MAIN: runApp OK` - Após runApp
- `MAIN: PostFrameCallback` - No callback pós-frame

**Checkpoints de falha:**
- `MAIN: FAILED - initializeLocationService: <erro>`
- `MAIN: FAILED - inside runZonedGuarded: <erro>`
- `MAIN: FAILED - unhandled: <erro>`

### 2. Logs Detalhados com print()

Cada etapa agora loga com `print()` diretamente (não depende de AppLogger):

```
[MAIN] ========================================
[MAIN] APP INICIANDO - Android 16 Debug
[MAIN] ========================================
[MAIN] Inicializando WidgetsFlutterBinding...
[MAIN] ✅ WidgetsFlutterBinding OK
[MAIN] Configurando orientação...
[MAIN] ✅ Orientação OK
...
```

### 3. Try/Catch em Cada Etapa

Cada etapa crítica está envolvida em try/catch:
- Inicialização do binding
- Configuração de handlers
- Inicialização do serviço
- Chamada de runApp
- PostFrameCallback

### 4. Captura de Erros Global

- `runZonedGuarded` captura erros não tratados
- `FlutterError.onError` captura erros do Flutter
- `PlatformDispatcher.instance.onError` captura erros da plataforma

## Como Ver os Logs

### Opção 1: Script Automático (Recomendado)

```bash
./capture_logs_android16.sh
```

Este script:
- Limpa logs antigos
- Aguarda dispositivo
- Captura apenas logs relevantes
- Filtra por tags importantes

### Opção 2: Logcat Manual

```bash
# Limpar logs
adb logcat -c

# Capturar logs do app
adb logcat | grep -E "MAIN|CHECKPOINT|CRASH|ERROR|Flutter|AndroidRuntime|FATAL"

# Ou capturar TUDO e salvar em arquivo
adb logcat > android16_logs.txt
```

### Opção 3: Ver Checkpoints no App

1. Abra o app (mesmo que feche)
2. Reabra o app
3. Verifique o Card "🔍 Diagnóstico"
4. Veja "Último Checkpoint" - indica onde parou

## O Que Procurar nos Logs

### Se o app crashar ANTES de qualquer log:

```
[MAIN] ========================================
[MAIN] APP INICIANDO - Android 16 Debug
```

**Se NÃO aparecer isso:**
- O app está crashando no nível nativo (Kotlin/Java)
- Verificar `adb logcat | grep -i "fatal\|crash\|exception"`

### Se aparecer logs mas parar em algum ponto:

Procurar pelo último checkpoint:

```
[CHECKPOINT] ✅ Salvo: MAIN: before initializeLocationService
```

**Se parar aqui:**
- Problema na inicialização do serviço
- Verificar logs de `LocationService`

### Se aparecer erro:

```
[MAIN] ❌ ERRO CRÍTICO dentro runZonedGuarded: <erro>
[MAIN] Stack: <stack trace>
```

**Copiar o erro completo e verificar:**
- Tipo de exceção
- Stack trace completo
- Linha do código onde falhou

## Exemplos de Problemas Comuns

### 1. Zone Mismatch

```
FlutterError: Zone mismatch. The Flutter bindings were initialized in a different zone...
```

**Solução:** Já corrigido - verificar se não há `WidgetsFlutterBinding` fora do `runZonedGuarded`

### 2. Permissão Negada

```
[MAIN] ❌ ERRO: MissingPluginException
```

**Solução:** Verificar se todas as permissões estão no AndroidManifest.xml

### 3. Serviço Não Inicia

```
[MAIN] ❌ ERRO ao inicializar serviço: <erro>
```

**Solução:** Verificar logs de `LocationService` e permissões de notificação

### 4. Crash Nativo

```
FATAL EXCEPTION: main
Process: com.example.tracker_consultomaq, PID: 12345
java.lang.RuntimeException: ...
```

**Solução:** Verificar código Kotlin/Java (BootReceiver, MainActivity)

## Próximos Passos

1. **Instalar APK no Android 16**
2. **Executar script de captura:**
   ```bash
   ./capture_logs_android16.sh
   ```
3. **Abrir o app no celular**
4. **Copiar TODOS os logs que aparecerem**
5. **Verificar último checkpoint no app (se conseguir abrir)**
6. **Enviar logs completos para análise**

## Arquivos Modificados

1. ✅ `lib/main.dart` - Checkpoints e logs muito cedo
2. ✅ `capture_logs_android16.sh` - Script para capturar logs
3. ✅ `DEBUG_ANDROID_16.md` - Este documento

## Importante

- **Checkpoints são salvos mesmo se o app crashar**
- **Logs aparecem no logcat mesmo se o app fechar**
- **Último checkpoint indica exatamente onde parou**
- **Sempre capturar logs completos para diagnóstico**





