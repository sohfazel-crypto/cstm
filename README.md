# Tracker Consultomaq

App Flutter para rastreamento de localização em segundo plano usando Foreground Service no Android.

## 📋 Funcionalidades

- ✅ **Foreground Service Real**: Rastreamento continua mesmo com app fechado
- ✅ **Notificação Persistente**: Notificação sempre visível na barra de status
- ✅ **Captura Automática**: Localização capturada a cada 10 minutos
- ✅ **Envio para API**: Dados enviados automaticamente para servidor
- ✅ **UI Completa**: Interface simples com status e última localização
- ✅ **Início Automático no Boot**: Serviço inicia automaticamente após reiniciar celular
- ✅ **Fila Offline**: Salva localizações quando sem internet e reenvia automaticamente

## 🛠️ Tecnologias

- **Flutter**: Framework multiplataforma
- **flutter_background_service**: Serviço em segundo plano
- **flutter_local_notifications**: Notificações locais
- **geolocator**: Captura de localização GPS
- **permission_handler**: Gerenciamento de permissões
- **http**: Comunicação HTTP com API
- **connectivity_plus**: Detecção de conectividade
- **sqflite**: Banco de dados SQLite para fila offline
- **shared_preferences**: Armazenamento de preferências

## 📦 Instalação

1. Clone o repositório
2. Instale as dependências:
   ```bash
   flutter pub get
   ```
3. Compile o APK:
   ```bash
   flutter build apk --debug
   ```
   Ou para release:
   ```bash
   flutter build apk --release
   ```

## 🚀 Como Usar

1. **Instale o APK** no dispositivo Android
2. **Abra o app** e clique em "Iniciar Rastreamento"
3. **Permita todas as permissões** quando solicitado:
   - Localização (básica)
   - Localização em segundo plano ("Sempre")
   - Notificações
   - Ignorar otimização de bateria
4. **A notificação aparecerá** na barra de status
5. **Você pode fechar o app** - o rastreamento continua funcionando

## ⚙️ Configurações Importantes no Android

### 1. Permitir Localização "Sempre"

1. Vá em **Configurações** → **Apps** → **Tracker Consultomaq** → **Permissões**
2. Selecione **Localização**
3. Escolha **"Sempre"** (não apenas "Enquanto usar o app")

### 2. Desativar Otimização de Bateria

1. Vá em **Configurações** → **Apps** → **Tracker Consultomaq** → **Bateria**
2. Selecione **"Não otimizar"** ou **"Gerenciamento de bateria"** → **"Não otimizar"**

**OU**

1. Vá em **Configurações** → **Bateria** → **Otimização de bateria**
2. Encontre **Tracker Consultomaq**
3. Selecione **"Não otimizar"**

### 3. Manter Notificações Ativas

1. Vá em **Configurações** → **Apps** → **Tracker Consultomaq** → **Notificações**
2. Certifique-se de que as notificações estão **ativadas**

## 🧪 Checklist de Teste

### Teste A: Iniciar no Boot
- [ ] Habilite o rastreamento no app
- [ ] Reinicie o celular completamente
- [ ] Após reiniciar, verifique se a notificação aparece automaticamente
- [ ] Verifique logs: `adb logcat | grep -E "(BOOT|LocationService)"`
- [ ] Deve aparecer: `[BOOT] starting service`

### Teste B: Fila Offline
- [ ] Inicie o rastreamento
- [ ] Desligue WiFi e dados móveis
- [ ] Aguarde algumas capturas (10 minutos cada)
- [ ] Verifique na UI que o contador de "Pendentes" aumenta
- [ ] Verifique logs: `[BG] enqueue offline id=... pending=...`
- [ ] Reative WiFi/dados
- [ ] Aguarde 1-2 minutos
- [ ] Verifique logs: `[FLUSH] Enviados X/Y`
- [ ] Verifique que contador de pendências vai a zero
- [ ] Verifique que dados foram enviados para API

### Teste C: Modo Online Normal
- [ ] Com internet ativa, inicie rastreamento
- [ ] Verifique logs: `[BG] sent ok`
- [ ] Verifique que NÃO aparece `enqueue offline`
- [ ] Contador de pendências deve permanecer em 0

## 🧪 Checklist de Teste (Original)

### Teste 1: Iniciar Rastreamento
- [ ] App abre sem erros
- [ ] Botão "Iniciar Rastreamento" funciona
- [ ] Permissões são solicitadas corretamente
- [ ] Notificação aparece imediatamente após iniciar
- [ ] Status muda para "Rodando"

### Teste 2: Funcionamento em Segundo Plano
- [ ] Inicie o rastreamento
- [ ] Feche o app completamente (swipe away)
- [ ] Verifique que a notificação permanece visível
- [ ] Aguarde 1-2 minutos
- [ ] Verifique logs (veja seção abaixo) - deve mostrar capturas periódicas

### Teste 3: Reabrir App
- [ ] Com rastreamento ativo, feche o app
- [ ] Reabra o app
- [ ] Status deve mostrar "Rodando"
- [ ] Última localização deve estar visível

### Teste 4: Parar Rastreamento
- [ ] Clique em "Parar Rastreamento"
- [ ] Status muda para "Parado"
- [ ] Notificação desaparece
- [ ] Serviço para completamente

### Teste 5: Verificar Envio para API
- [ ] Inicie rastreamento
- [ ] Verifique logs do servidor ou use ferramentas de debug
- [ ] Deve receber requisições POST a cada 30 segundos
- [ ] Payload deve conter: latitude, longitude, device_id, etc.

## 📊 Verificar Logs

### Via ADB (Android Debug Bridge)

1. **Conecte o dispositivo** via USB
2. **Ative USB Debugging** nas opções de desenvolvedor
3. **Execute**:
   ```bash
   adb logcat | grep -E "(LocationService|BG|FLUSH|BOOT|API|CRASH)"
   ```

   Ou para logs mais detalhados:
   ```bash
   adb logcat | grep -E "\[(LocationService|BG|FLUSH|BOOT|API|CRASH|UI)\]"
   ```

### Logs Importantes a Procurar

- `[LocationService] [INFO] === SERVIÇO INICIADO ===` - Serviço iniciou
- `[LocationService] [SUCCESS] Notificação criada` - Notificação criada
- `[BG] [INFO] lat=..., lng=..., accuracy=..., time=...` - Localização capturada
- `[API] [SUCCESS] Enviado` - Dados enviados para API
- `[BOOT] [INFO] starting service` - Serviço iniciado após boot
- `[CRASH] [ERROR]` - Erros críticos (não deveria aparecer)

### Via Android Studio

1. Abra **Android Studio**
2. Conecte o dispositivo
3. Vá em **View** → **Tool Windows** → **Logcat**
4. Filtre por: `flutter`, `LocationService`, `BG`

## 🔍 Debug de Problemas

### Problema: App fecha ao iniciar rastreamento

**Solução:**
1. Verifique logs via `adb logcat`
2. Certifique-se de que todas as permissões foram concedidas
3. Verifique se a otimização de bateria está desativada
4. Tente reiniciar o dispositivo

### Problema: Notificação não aparece

**Solução:**
1. Verifique permissão de notificações nas configurações
2. Verifique se o canal de notificação foi criado (logs)
3. Tente desinstalar e reinstalar o app

### Problema: Rastreamento para quando app fecha

**Solução:**
1. Verifique se otimização de bateria está desativada
2. Verifique se permissão de localização está em "Sempre"
3. Verifique logs para erros do serviço
4. Alguns fabricantes (Xiaomi, Huawei) têm configurações adicionais de economia de energia

### Problema: Localização não é capturada

**Solução:**
1. Verifique se GPS está ativo
2. Verifique permissões de localização
3. Tente ao ar livre (melhor sinal GPS)
4. Verifique logs para erros do Geolocator

## 📱 Compatibilidade

- **Android mínimo**: 10.0 (API 29)
- **Android recomendado**: 12.0+ (API 31+)
- **Testado em**: Android 10, 11, 12, 13, 14, 15, 16
- **Android 16 (API 36)**: ✅ Totalmente compatível e testado

## 📝 Estrutura do Projeto

```
lib/
├── main.dart                 # Ponto de entrada
├── services/
│   └── location_service.dart # Serviço de rastreamento
└── ui/
    └── home_screen.dart       # Interface do usuário
```

## 🔧 Configurações

### Alterar Intervalo de Captura

Edite `lib/services/location_service.dart`:

```dart
const int locationUpdateIntervalSeconds = 30; // Altere aqui (em segundos)
```

### Alterar URL da API

Edite `lib/services/location_service.dart`:

```dart
const apiUrl = 'https://intranet.consultomaq.net/api/location/log';
```

## 📄 Licença

Este projeto é privado e de uso interno.

## 👨‍💻 Desenvolvimento

Para desenvolvimento e debug:

1. Execute em modo debug:
   ```bash
   flutter run
   ```

2. Monitore logs:
   ```bash
   flutter logs
   ```

3. Build APK debug:
   ```bash
   flutter build apk --debug
   ```

## ⚠️ Notas Importantes

- O app **requer** permissão de localização "Sempre" para funcionar em segundo plano
- Otimização de bateria **deve** estar desativada
- Notificações **devem** estar ativas
- Alguns fabricantes podem ter configurações adicionais de economia de energia que precisam ser desativadas

## 🐛 Reportar Problemas

Se encontrar problemas:

1. Capture os logs via `adb logcat`
2. Anote o modelo do dispositivo e versão do Android
3. Descreva os passos para reproduzir o problema
4. Inclua screenshots se relevante
