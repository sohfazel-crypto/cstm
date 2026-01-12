# 🧪 Teste no Android 16 (API 36)

## Checklist de Teste Completo

### Pré-requisitos

1. ✅ Desinstale versão antiga completamente
2. ✅ Instale novo APK: `build/app/outputs/flutter-apk/app-debug.apk`
3. ✅ Conecte dispositivo via USB com USB Debugging ativo

### Teste 1: Iniciar Rastreamento

- [ ] Abra o app
- [ ] Clique em "Iniciar Rastreamento"
- [ ] **NÃO deve crashar**
- [ ] Permissões são solicitadas em ordem:
  - [ ] Notificação (Android 13+)
  - [ ] Localização básica
  - [ ] Localização "Sempre" (background)
  - [ ] Ignorar otimização de bateria
- [ ] Notificação aparece **IMEDIATAMENTE** após conceder permissões
- [ ] Status muda para "Rodando"
- [ ] Última localização aparece na tela

**Logs esperados:**
```bash
adb logcat | grep LocationService
```
Deve mostrar:
```
[LocationService] [INFO] Iniciando serviço...
[LocationService] [SUCCESS] setAsForegroundService OK
[LocationService] [SUCCESS] Notificação criada
[LocationService] [SUCCESS] Serviço confirmado rodando
```

### Teste 2: Funcionamento em Segundo Plano

- [ ] Com rastreamento ativo, feche o app completamente (swipe away)
- [ ] Notificação **deve permanecer visível**
- [ ] Aguarde 10 minutos (ou force captura)
- [ ] Verifique logs:
  ```bash
  adb logcat | grep -E "\[BG\]"
  ```
- [ ] Deve mostrar: `[BG] [INFO] lat=..., lng=..., accuracy=..., time=...`
- [ ] Verifique se dados foram enviados para API

### Teste 3: Reabrir App

- [ ] Com rastreamento ativo, feche o app
- [ ] Reabra o app
- [ ] Status deve mostrar "Rodando"
- [ ] Última localização deve estar visível
- [ ] Contador de pendências deve estar atualizado

### Teste 4: Boot Automático

- [ ] Habilite rastreamento no app
- [ ] Reinicie o celular completamente
- [ ] Após reiniciar, aguarde 15-20 segundos
- [ ] Verifique logs:
  ```bash
  adb logcat | grep -E "\[BOOT\]"
  ```
- [ ] Deve mostrar:
  ```
  [BOOT] [INFO] Received action: android.intent.action.BOOT_COMPLETED
  [BOOT] [INFO] tracking_enabled: true
  [BOOT] [INFO] starting service
  [BOOT] [INFO] ✅ MainActivity iniciada
  ```
- [ ] Notificação deve aparecer automaticamente
- [ ] App pode abrir automaticamente (ou não, dependendo do Android)

### Teste 5: Fila Offline

- [ ] Inicie rastreamento
- [ ] Desligue WiFi e dados móveis
- [ ] Aguarde algumas capturas (10 min cada)
- [ ] Verifique na UI que contador de "Pendentes" aumenta
- [ ] Verifique logs: `[BG] [INFO] enqueue offline ... pending=...`
- [ ] Reative WiFi/dados
- [ ] Aguarde 1-2 minutos
- [ ] Verifique logs: `[FLUSH] [SUCCESS] Enviados X/Y`
- [ ] Contador de pendências deve ir a zero

### Teste 6: Tratamento de Erros

- [ ] Tente iniciar sem conceder permissão de notificação
- [ ] App **NÃO deve crashar**
- [ ] Deve mostrar mensagem clara: "PERMISSÃO DE NOTIFICAÇÃO NECESSÁRIA"
- [ ] Tente iniciar sem GPS ativo
- [ ] App **NÃO deve crashar**
- [ ] Deve mostrar: "GPS desligado"

## Comandos de Logcat

### Logs Gerais
```bash
adb logcat | grep -E "\[(LocationService|BG|FLUSH|BOOT|API|CRASH)\]"
```

### Apenas Erros
```bash
adb logcat | grep -E "\[.*\] \[ERROR\]"
```

### Apenas Sucessos
```bash
adb logcat | grep -E "\[.*\] \[SUCCESS\]"
```

### Logs de Boot
```bash
adb logcat | grep -E "\[BOOT\]"
```

### Logs de Captura
```bash
adb logcat | grep -E "\[BG\]"
```

### Logs de API
```bash
adb logcat | grep -E "\[API\]"
```

### Capturar Logs Completos
```bash
adb logcat > android16_test.log
# Reproduza o problema
# Pressione Ctrl+C
# Analise o arquivo android16_test.log
```

## Problemas Conhecidos e Soluções

### Problema: App crasha ao iniciar rastreamento

**Solução:**
1. Verifique permissão de notificação (Android 13+)
2. Verifique logs: `adb logcat | grep CRASH`
3. Certifique-se de que todas as permissões foram concedidas
4. Desative otimização de bateria

### Problema: Notificação não aparece

**Solução:**
1. Verifique permissão de notificação nas configurações
2. Verifique logs: `[LocationService] [SUCCESS] Notificação criada`
3. Tente desinstalar e reinstalar o app

### Problema: Serviço não inicia após boot

**Solução:**
1. Verifique logs: `adb logcat | grep BOOT`
2. Certifique-se de que `tracking_enabled=true` está salvo
3. Alguns fabricantes podem bloquear auto-start - verifique configurações do fabricante

### Problema: Localização não é capturada

**Solução:**
1. Verifique permissão de localização "Sempre"
2. Verifique se GPS está ativo
3. Verifique logs: `[BG] [INFO] lat=...`
4. Tente ao ar livre (melhor sinal GPS)

## Critérios de Aceite Android 16

✅ **Ao clicar "Iniciar rastreamento":**
- Não crasha
- Aparece notificação persistente
- Logs mostram `[BG] [INFO] lat=... lng=...`

✅ **Fechar app (swipe away):**
- Serviço continua rodando
- Notificação permanece visível
- Logs continuam aparecendo

✅ **Reabrir app:**
- Status "Rodando" permanece
- Última localização visível

✅ **Se faltar permissão:**
- App não crasha
- Mostra mensagem clara
- Não tenta iniciar serviço

✅ **Após reiniciar celular:**
- Serviço inicia automaticamente (se habilitado)
- Notificação aparece
- Logs mostram `[BOOT] [INFO] starting service`

## Verificação Final

Execute este comando para verificar se tudo está funcionando:

```bash
adb logcat -c  # Limpar logs
# Inicie o rastreamento
adb logcat | grep -E "\[(LocationService|BG|FLUSH|BOOT|API)\]" | head -50
```

Deve mostrar uma sequência de logs de sucesso sem erros críticos.





