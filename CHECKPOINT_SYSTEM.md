# ✅ Sistema de Checkpoints Implementado

## Objetivo

Rastrear exatamente em qual etapa do fluxo "Iniciar Rastreamento" o app falha ou é encerrado no Android 14/16.

## Implementação

### 1. CheckpointStore (`lib/diagnostics/checkpoint_store.dart`)

Armazena checkpoints persistentes usando `SharedPreferences`:

- `setCheckpoint(String value)` - Salva checkpoint com timestamp e Android SDK
- `getCheckpoint()` - Retorna último checkpoint salvo
- `clearCheckpoint()` - Limpa checkpoint
- `hasCheckpoint()` - Verifica se há checkpoint salvo

**Dados salvos:**
- Valor do checkpoint (string)
- Timestamp (ISO 8601)
- Android SDK version

### 2. Checkpoints no Fluxo de Start

O método `_startTracking()` agora salva checkpoints antes e depois de cada etapa:

1. `START: clicked` - Usuário clicou no botão
2. `START: checking notification permission` - Verificando permissão de notificação
3. `START: notification permission OK` - Permissão OK
4. `START: checking location permission` - Verificando permissão de localização
5. `START: location permission OK` - Permissão OK
6. `START: checking GPS` - Verificando GPS
7. `START: GPS OK` - GPS OK
8. `START: checking battery optimization` - Verificando otimização de bateria
9. `START: battery optimization OK` - Otimização OK
10. `START: configuring background service` - Configurando serviço
11. `START: starting service` - Iniciando serviço
12. `START: service started` - Serviço iniciado
13. `START: subscribing to service events` - Subscrevendo eventos
14. `START: SUCCESS - tracking started` - Sucesso

**Checkpoints de falha:**
- `START: FAILED - notification permission denied`
- `START: FAILED - location permission denied`
- `START: FAILED - GPS disabled`
- `START: FAILED - service start returned false`
- `START: FAILED - exception: <mensagem>`
- `START: cancelled - battery optimization`

### 3. UI - Card de Diagnóstico

O Card de Diagnóstico agora mostra:

**Se houver checkpoint:**
- Último Checkpoint (valor)
- Checkpoint Timestamp
- Checkpoint Android (SDK version)
- Botão "Limpar Checkpoint"

**Se houver erro:**
- Último Erro Crítico (título, mensagem, origem, Android, timestamp)
- Stack trace (expandível)
- Botões "Copiar Stack" e "Limpar Erro"

**Comportamento:**
- Card aparece se houver checkpoint OU erro
- Cor: Laranja se só checkpoint, Vermelho se houver erro
- Checkpoint e erro podem aparecer juntos

### 4. Settings NÃO Abre Automaticamente

**ANTES (ERRADO):**
- App abria Settings automaticamente ao detectar permissão negada
- Causava navegação indesejada e possível crash

**AGORA (CORRETO):**
- App mostra AlertDialog com opções:
  - "Cancelar" - Fecha dialog
  - "Abrir Configurações" - Usuário escolhe abrir
- Settings só abre se usuário clicar explicitamente

**Aplicado em:**
- Permissão de notificação negada
- Permissão de localização negada
- GPS desligado
- Otimização de bateria (já tinha modal, mantido)

### 5. Logs Detalhados

Cada etapa do fluxo agora loga com `AppLogger`:

```dart
await AppLogger.info(AppLogger.tagSTART, 'Verificando permissão de notificação...', includeAndroidVersion: true);
await AppLogger.success(AppLogger.tagSTART, '✅ Rastreamento iniciado com sucesso!');
AppLogger.error(AppLogger.tagCRASH, 'Erro ao iniciar rastreamento', e, stack);
```

**Tags usadas:**
- `tagSTART` - Fluxo de inicialização
- `tagPERM` - Verificações de permissão
- `tagCRASH` - Erros críticos

**Logs incluem:**
- Android SDK version (quando `includeAndroidVersion: true`)
- Timestamp
- Mensagem clara

### 6. Captura de Erros Robusta

**Try/Catch em `_startTracking()`:**
- Captura qualquer exceção
- Salva checkpoint de falha
- Salva erro em `DiagnosticsStore`
- Mostra SnackBar com erro
- NÃO crasha a UI
- Atualiza UI com checkpoint e erro

## Como Usar

### Testar no Android 14/16

1. **Instalar APK**: `build/app/outputs/flutter-apk/app-debug.apk`
2. **Abrir app**
3. **Clicar "Iniciar Rastreamento"**
4. **Se app fechar ou falhar:**
   - Reabrir app
   - Verificar Card "🔍 Diagnóstico"
   - Ver "Último Checkpoint" - indica onde parou
   - Ver "Último Erro" - se houver erro

### Exemplo de Checkpoint

```
Último Checkpoint: START: checking GPS
Checkpoint Timestamp: 15/01/2025 14:30:25
Checkpoint Android: 34 (Android 14)
```

Isso indica que o app parou ao verificar GPS.

### Ver Logs

```bash
adb logcat | grep -E "\[START\]|\[PERM\]|\[CRASH\]|CheckpointStore"
```

## Arquivos Modificados

1. ✅ `lib/diagnostics/checkpoint_store.dart` - **NOVO**
2. ✅ `lib/ui/home_screen.dart` - Instrumentado com checkpoints
3. ✅ `lib/services/location_service.dart` - Já tinha logs, mantido

## Critérios de Aceite

✅ **Checkpoints persistentes** - Salvos em SharedPreferences  
✅ **UI mostra último checkpoint** - Card de Diagnóstico atualizado  
✅ **Settings não abre automaticamente** - Apenas com clique do usuário  
✅ **Logs detalhados** - Cada etapa logada  
✅ **Captura de erros** - Try/catch robusto  
✅ **Android 12 compatível** - Mantém funcionamento  
✅ **Android 14/16** - Checkpoints ajudam a diagnosticar falhas  

## Próximos Passos

Se o app ainda fechar no Android 14/16:

1. Verificar "Último Checkpoint" no Card de Diagnóstico
2. Verificar logs com `adb logcat`
3. Identificar etapa que causa crash
4. Aplicar correção específica para aquela etapa





