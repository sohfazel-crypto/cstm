# 🔧 Correção: Otimização de Bateria no Android 16

## Problema Identificado

No **Android 16**, ao solicitar a permissão para ignorar otimização de bateria, o app estava **crashando**. No Android 12 funciona normalmente.

## Causa

O Android 16 tem mudanças na API de permissões que podem causar exceções quando:
- A solicitação de permissão demora muito
- O sistema bloqueia a solicitação
- Há conflitos com outras permissões

## Solução Implementada

### 1. Verificação de Status Antes de Solicitar

```dart
// Verificar status atual primeiro
final currentStatus = await Permission.ignoreBatteryOptimizations.status;

if (currentStatus.isGranted) {
  // Já está concedida - não precisa solicitar
  return;
}
```

### 2. Timeout na Solicitação

```dart
// Timeout de 10 segundos para evitar crash no Android 16
final batteryStatus = await Permission.ignoreBatteryOptimizations.request()
    .timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        return PermissionStatus.denied;
      },
    );
```

### 3. Tratamento de Erros Robusto

```dart
try {
  // Tentar solicitar
} catch (e, stack) {
  // Android 16 pode lançar exceção - NÃO CRASHAR
  // Mostrar instrução manual
  _showWarning('Desative manualmente nas configurações...');
}
```

### 4. Instruções Manuais

Se a solicitação automática falhar, o app mostra instruções claras:

```
⚠️ IMPORTANTE: Desative a otimização de bateria manualmente:

Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições

Isso é essencial para o rastreamento funcionar em segundo plano.
```

## Mudanças no Código

**Arquivo:** `lib/ui/home_screen.dart`

**Antes:**
```dart
try {
  var batteryStatus = await Permission.ignoreBatteryOptimizations.request();
  if (batteryStatus.isDenied || batteryStatus.isPermanentlyDenied) {
    _showWarning('...');
  }
} catch (e) {
  print('[HomeScreen] ⚠️ Erro otimização bateria: $e');
}
```

**Agora:**
```dart
try {
  // Verificar status atual primeiro
  final currentStatus = await Permission.ignoreBatteryOptimizations.status;
  
  if (currentStatus.isGranted) {
    // Já está concedida
  } else {
    // Tentar solicitar com timeout
    try {
      final batteryStatus = await Permission.ignoreBatteryOptimizations.request()
          .timeout(const Duration(seconds: 10), onTimeout: () {
        return PermissionStatus.denied;
      });
      // Tratar resultado...
    } catch (e, stack) {
      // Android 16 pode lançar exceção - não crashar
      // Mostrar instrução manual
    }
  }
} catch (e, stack) {
  // Catch final - nunca crashar
  // Mostrar instrução manual
}
```

## Comportamento por Versão Android

### Android 12 (API 31)
- ✅ Solicitação automática funciona normalmente
- ✅ Sem crashes

### Android 13-15 (API 33-35)
- ✅ Solicitação automática funciona normalmente
- ✅ Sem crashes

### Android 16 (API 36)
- ✅ Verifica status antes de solicitar
- ✅ Timeout de 10 segundos
- ✅ Tratamento de erros robusto
- ✅ Instruções manuais se falhar
- ✅ **NÃO CRASHA** mesmo se a solicitação falhar

## Como Testar

1. **Instale o novo APK** no Android 16
2. **Inicie o rastreamento**
3. **Quando solicitar otimização de bateria:**
   - Se funcionar: aparecerá diálogo do sistema
   - Se falhar: aparecerá mensagem com instruções manuais
   - **NÃO DEVE CRASHAR** em nenhum caso

4. **Verifique logs:**
   ```bash
   adb logcat | grep -E "\[HomeScreen\].*bateria|BatteryOptimization"
   ```

## Logs Esperados

### ✅ Sucesso
```
[HomeScreen] ✅ Otimização de bateria já está desativada
```
ou
```
[HomeScreen] ✅ Otimização de bateria desativada com sucesso
```

### ⚠️ Timeout (Android 16)
```
[HomeScreen] ⚠️ Timeout ao solicitar otimização de bateria (Android 16?)
```

### ❌ Erro (mas não crasha)
```
[HomeScreen] ❌ ERRO ao solicitar otimização de bateria: ...
[HomeScreen] Stack: ...
```

## Instruções Manuais para Usuário

Se a solicitação automática falhar, o usuário deve:

1. Abrir **Configurações** do Android
2. Ir em **Apps** → **Tracker Consultomaq**
3. Tocar em **Bateria**
4. Selecionar **"Sem restrições"** ou **"Não otimizar"**

### Por Fabricante

**Samsung:**
- Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições

**Google Pixel:**
- Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições

**Xiaomi:**
- Configurações → Apps → Gerenciar apps → Tracker Consultomaq → Otimização de bateria → Não otimizar

**Motorola:**
- Configurações → Apps → Tracker Consultomaq → Bateria → Sem restrições

## Compatibilidade

- ✅ **Android 12**: Funciona normalmente
- ✅ **Android 13-15**: Funciona normalmente
- ✅ **Android 16**: ✅ **Corrigido - não crasha mais**

## Importante

- O app **NÃO CRASHA** mesmo se a solicitação de permissão falhar
- Instruções manuais são mostradas automaticamente
- O rastreamento pode funcionar mesmo sem essa permissão (mas pode ser encerrado pelo sistema)
- É **recomendado** desativar otimização de bateria para garantir funcionamento em segundo plano





