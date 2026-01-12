# Versões do Android Suportadas

## Versão Mínima

**Android 5.0 (API 21) - Lollipop**

O app foi configurado para funcionar a partir do Android 5.0, que é o mínimo padrão do Flutter.

## Funcionalidades por Versão

### ✅ Android 5.0 - 8.1 (API 21-27)
- ✅ App funciona e abre
- ✅ Captura de localização básica
- ⚠️ **Limitações:**
  - Foreground Service pode ter comportamento limitado
  - Localização em segundo plano pode não funcionar perfeitamente
  - Notificações funcionam, mas sem controle fino

### ✅ Android 9.0+ (API 28+)
- ✅ Foreground Service completo
- ✅ Melhor gerenciamento de bateria
- ✅ Notificações melhoradas

### ✅ Android 10.0+ (API 29+) - **RECOMENDADO**
- ✅ **Foreground Service com localização** (FOREGROUND_SERVICE_LOCATION)
- ✅ **Localização em segundo plano** (ACCESS_BACKGROUND_LOCATION)
- ✅ Funcionalidade completa do rastreamento
- ✅ Funciona perfeitamente com tela bloqueada

### ✅ Android 13+ (API 33+)
- ✅ Todas as funcionalidades anteriores
- ✅ Controle de permissão de notificações (POST_NOTIFICATIONS)
- ✅ Melhorias de segurança

## Resumo

| Versão Android | API | Status | Observações |
|----------------|-----|--------|-------------|
| 5.0 - 8.1 | 21-27 | ⚠️ Funcional com limitações | Pode não funcionar em segundo plano |
| 9.0 - 9.x | 28-29 | ✅ Funcional | Foreground Service completo |
| 10.0+ | 29+ | ✅ **RECOMENDADO** | Funcionalidade completa |
| 13.0+ | 33+ | ✅ **ÓTIMO** | Todas as funcionalidades + melhorias |

## Requisitos Específicos

### Para Rastreamento em Segundo Plano (Essencial)
- **Mínimo: Android 10.0 (API 29)**
- Necessário para `FOREGROUND_SERVICE_LOCATION`
- Necessário para `ACCESS_BACKGROUND_LOCATION`

### Permissões por Versão

- **Android 5.0-9.x**: Permissões básicas de localização
- **Android 10.0+**: Permissão de localização em segundo plano (solicitada separadamente)
- **Android 13+**: Permissão de notificações (solicitada separadamente)

## Recomendação

**Para uso em produção, recomenda-se Android 10.0 ou superior** para garantir:
- ✅ Rastreamento contínuo em segundo plano
- ✅ Funcionamento com tela bloqueada
- ✅ Melhor gerenciamento de bateria
- ✅ Todas as funcionalidades do app

## Verificar Versão do Android

No dispositivo Android:
1. Configurações > Sobre o telefone
2. Versão do Android

Ou via ADB:
```bash
adb shell getprop ro.build.version.release
adb shell getprop ro.build.version.sdk
```







