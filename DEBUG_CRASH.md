# Debug - App Fechando ao Iniciar Rastreamento

## Passos para Capturar Logs

### 1. Conecte o dispositivo via USB

```bash
adb devices
```

### 2. Limpe os logs antigos

```bash
adb logcat -c
```

### 3. Execute o script de captura de logs

```bash
./capturar_logs.sh
```

OU manualmente:

```bash
adb logcat | grep -E "(flutter|FATAL|AndroidRuntime|Exception|Error|tracker)"
```

### 4. Abra o app no celular

1. Abra o app "Tracker Consultomaq"
2. Clique em "Iniciar Rastreamento"
3. Observe os logs no terminal

### 5. Copie os logs completos

Quando o app fechar, copie TODOS os logs que apareceram, especialmente:
- Linhas com "FATAL"
- Linhas com "Exception"
- Linhas com "Error"
- Linhas com "flutter"

## Comandos Úteis

### Ver todos os logs do Flutter:
```bash
adb logcat | grep flutter
```

### Ver apenas erros:
```bash
adb logcat *:E
```

### Ver logs do app específico:
```bash
adb logcat | grep tracker_consultomaq
```

### Salvar logs em arquivo:
```bash
adb logcat > logs.txt
```

## Possíveis Problemas e Soluções

### Problema 1: Permissão negada
**Sintoma**: App fecha imediatamente
**Solução**: Verificar se todas as permissões foram concedidas

### Problema 2: Serviço não inicia
**Sintoma**: Botão fica desabilitado ou app fecha
**Solução**: Verificar AndroidManifest.xml

### Problema 3: Erro de rede
**Sintoma**: App funciona mas não envia dados
**Solução**: Verificar conexão e URL da API

## Enviar Logs

Quando capturar os logs, envie:
1. Os últimos 100-200 linhas do logcat
2. Versão do Android do dispositivo
3. Modelo do dispositivo









