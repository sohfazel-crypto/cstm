# Debug Simples - App Fechando

## Código Simplificado

Simplifiquei TODO o código para o mínimo necessário:
- ✅ Código limpo e direto
- ✅ Sem delays desnecessários
- ✅ Logs claros em cada passo
- ✅ Tratamento de erro em tudo

## Como Testar

1. **Instale o APK**
2. **Abra o app**
3. **Clique em "Iniciar Rastreamento"**
4. **Observe os logs no terminal:**

```bash
adb logcat | grep -E "(flutter|tracker|SERVIÇO|INICIANDO|ERRO)"
```

## O que os Logs Devem Mostrar

### Se funcionar:
```
=== INICIANDO RASTREAMENTO ===
✅ Serviço iniciado
🚀 SERVIÇO INICIADO
✅ Notificação criada
✅ Timer iniciado
⏰ Timer: [data]
📍 Localização: [lat], [lng]
📤 Enviando: Lat=..., Lng=...
```

### Se não funcionar, os logs mostrarão:
- Onde está travando
- Qual erro específico
- Em que linha do código

## Possíveis Problemas

### 1. App fecha imediatamente
**Causa**: Erro ao solicitar permissão
**Log**: "❌ ERRO: [mensagem]"
**Solução**: Verificar permissões no AndroidManifest

### 2. App fecha após permissão
**Causa**: Erro ao iniciar serviço
**Log**: "❌ ERRO ao chamar startService"
**Solução**: Verificar configuração do serviço

### 3. Notificação não aparece
**Causa**: Canal de notificação não criado
**Log**: "⚠️ Erro notificação"
**Solução**: Verificar AndroidManifest

## Capturar Logs Completos

Execute ANTES de abrir o app:

```bash
adb logcat -c
adb logcat > logs.txt
```

Depois:
1. Abra o app
2. Clique em "Iniciar Rastreamento"
3. Pare o logcat (Ctrl+C)
4. Envie o arquivo logs.txt

## Arquivos Simplificados

- `lib/background_service.dart` - Código MÍNIMO (150 linhas)
- `lib/tracking_screen.dart` - Código MÍNIMO (120 linhas)
- Sem complexidades
- Fácil de debugar






