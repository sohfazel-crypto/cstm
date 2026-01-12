# 🔋 Otimizações para Economizar Bateria

## 📊 Situação Atual

**Configurações atuais:**
- ✅ `PRIORITY_BALANCED_POWER_ACCURACY` (Kotlin nativo) - **BOM**
- ⚠️ `LocationAccuracy.high` (Flutter) - **CONSOME MUITA BATERIA**
- ✅ Intervalo: 10 minutos (600s) - **RAZOÁVEL**
- ⚠️ Timer de notificação: 30 segundos - **PODE SER REDUZIDO**
- ⚠️ `timeLimit: 20 segundos` - **PODE SER REDUZIDO**

---

## 🎯 Estratégias de Otimização (Ordem de Implementação)

### 1. ⚡ **REDUZIR PRECISÃO DO GPS** (Impacto: ALTO | Dificuldade: BAIXA)

**Problema:** `LocationAccuracy.high` força GPS de alta precisão, consumindo muita bateria.

**Solução:** Usar precisão balanceada ou baixa quando não necessário.

**Implementação:**

```dart
// Em lib/services/location_service.dart, linha 489-492
// ANTES:
Position position = await Geolocator.getCurrentPosition(
  desiredAccuracy: LocationAccuracy.high,
  timeLimit: const Duration(seconds: 20),
);

// DEPOIS (Economia de Bateria):
Position position = await Geolocator.getCurrentPosition(
  desiredAccuracy: LocationAccuracy.medium, // OU LocationAccuracy.low
  timeLimit: const Duration(seconds: 10), // Reduzir timeout também
);
```

**Opções de precisão:**
- `LocationAccuracy.low` - ~100m precisão, **MUITO ECONOMICO**
- `LocationAccuracy.medium` - ~50m precisão, **ECONOMICO** (recomendado)
- `LocationAccuracy.high` - ~10m precisão, **CONSOME MUITA BATERIA**

**Economia estimada:** 30-50% de bateria

---

### 2. ⏱️ **AUMENTAR INTERVALO QUANDO PARADO** (Impacto: ALTO | Dificuldade: MÉDIA)

**Problema:** Captura a cada 10 minutos mesmo quando dispositivo está parado.

**Solução:** Detectar se dispositivo está parado e aumentar intervalo.

**Implementação:**

```dart
// Adicionar em lib/services/location_service.dart

// Constantes
const int locationUpdateIntervalSeconds = 600; // 10 min (padrão)
const int locationUpdateIntervalSecondsStationary = 1800; // 30 min (parado)
const double stationarySpeedThreshold = 0.5; // m/s (menos que 0.5 m/s = parado)

// Variável global para rastrear velocidade
double? _lastSpeed = null;
int _currentInterval = locationUpdateIntervalSeconds;

// Modificar _captureAndSendLocation para ajustar intervalo
Future<void> _captureAndSendLocation(...) async {
  // ... código existente ...
  
  final speed = position.speed;
  
  // Ajustar intervalo baseado na velocidade
  if (speed != null && speed < stationarySpeedThreshold) {
    // Dispositivo parado - usar intervalo maior
    if (_currentInterval != locationUpdateIntervalSecondsStationary) {
      _currentInterval = locationUpdateIntervalSecondsStationary;
      AppLogger.info(AppLogger.tagBG, 'Dispositivo parado - intervalo aumentado para 30 min');
    }
  } else {
    // Dispositivo em movimento - usar intervalo normal
    if (_currentInterval != locationUpdateIntervalSeconds) {
      _currentInterval = locationUpdateIntervalSeconds;
      AppLogger.info(AppLogger.tagBG, 'Dispositivo em movimento - intervalo normal (10 min)');
    }
  }
  
  _lastSpeed = speed;
}
```

**Economia estimada:** 20-40% quando parado

---

### 3. 🔄 **REDUZIR FREQUÊNCIA DE ATUALIZAÇÃO DE NOTIFICAÇÃO** (Impacto: MÉDIO | Dificuldade: BAIXA)

**Problema:** Notificação é recriada a cada 30 segundos, mesmo sem mudança.

**Solução:** Atualizar notificação apenas quando localização mudar significativamente.

**Implementação:**

```dart
// Em lib/services/location_service.dart, linha 728-762

// ANTES: Timer a cada 30 segundos
notificationTimer = Timer.periodic(
  const Duration(seconds: 30), // Recriar a cada 30 segundos
  ...
);

// DEPOIS: Timer a cada 2 minutos (ou remover se não necessário)
notificationTimer = Timer.periodic(
  const Duration(minutes: 2), // Recriar a cada 2 minutos
  ...
);
```

**OU melhor ainda:** Remover timer completamente e atualizar apenas quando localização mudar:

```dart
// Remover timer de notificação (linha 728-762)
// Atualizar notificação apenas em _processLocation quando localização mudar
```

**Economia estimada:** 5-10% de bateria

---

### 4. 🚫 **FILTRAR LOCALIZAÇÕES DUPLICADAS** (Impacto: MÉDIO | Dificuldade: BAIXA)

**Problema:** Envia localizações mesmo quando não mudou significativamente.

**Solução:** Não enviar se localização mudou < 10 metros.

**Implementação:**

```dart
// Adicionar em lib/services/location_service.dart

// Variável global para última localização enviada
double? _lastSentLat;
double? _lastSentLng;
DateTime? _lastSentTime;

// Em _processLocation, antes de enviar:
Future<void> _processLocation(...) async {
  // ... código existente ...
  
  // Filtrar duplicatas
  if (_lastSentLat != null && _lastSentLng != null) {
    final distance = Geolocator.distanceBetween(
      _lastSentLat!,
      _lastSentLng!,
      lat,
      lng,
    );
    
    // Se mudou menos de 10 metros E foi há menos de 5 minutos, não enviar
    if (distance < 10.0 && 
        _lastSentTime != null && 
        DateTime.now().difference(_lastSentTime!) < const Duration(minutes: 5)) {
      AppLogger.info(AppLogger.tagBG, 'Localização duplicada ignorada (distância: ${distance.toStringAsFixed(1)}m)');
      return; // Não processar/enviar
    }
  }
  
  // ... resto do código ...
  
  // Atualizar última localização enviada
  _lastSentLat = lat;
  _lastSentLng = lng;
  _lastSentTime = timestamp;
}
```

**Economia estimada:** 10-20% (reduz requisições HTTP e processamento)

---

### 5. ⏰ **REDUZIR TIMEOUT DE GPS** (Impacto: MÉDIO | Dificuldade: BAIXA)

**Problema:** Timeout de 20 segundos pode manter GPS ativo por muito tempo.

**Solução:** Reduzir timeout para 10 segundos.

**Implementação:**

```dart
// Em lib/services/location_service.dart, linha 489-492
Position position = await Geolocator.getCurrentPosition(
  desiredAccuracy: LocationAccuracy.balanced,
  timeLimit: const Duration(seconds: 10), // Reduzir de 20 para 10
);
```

**Economia estimada:** 5-10% de bateria

---

### 6. 🌙 **MODO NOTURNO (INTERVALO MAIOR À NOITE)** (Impacto: MÉDIO | Dificuldade: MÉDIA)

**Problema:** Captura a cada 10 minutos mesmo à noite quando dispositivo provavelmente está parado.

**Solução:** Aumentar intervalo durante horário noturno (ex: 22h-6h).

**Implementação:**

```dart
// Adicionar função para calcular intervalo baseado no horário
int _getIntervalBasedOnTime() {
  final hour = DateTime.now().hour;
  
  // Horário noturno: 22h às 6h
  if (hour >= 22 || hour < 6) {
    return 3600; // 1 hora à noite
  }
  
  return locationUpdateIntervalSeconds; // 10 minutos durante o dia
}

// Usar em _captureAndSendLocation ou no timer
locationTimer = Timer.periodic(
  Duration(seconds: _getIntervalBasedOnTime()),
  ...
);
```

**Economia estimada:** 15-25% durante horário noturno

---

### 7. 📱 **DETECÇÃO DE MOVIMENTO INTELIGENTE** (Impacto: ALTO | Dificuldade: ALTA)

**Problema:** Não detecta se dispositivo está realmente em movimento.

**Solução:** Usar sensores do dispositivo (acelerômetro) ou análise de velocidade.

**Implementação:**

```dart
// Adicionar dependência no pubspec.yaml:
// sensors_plus: ^4.0.0

// Detectar movimento usando acelerômetro
import 'package:sensors_plus/sensors_plus.dart';

StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
bool _isMoving = false;

void _startMotionDetection() {
  _accelerometerSubscription = accelerometerEventStream().listen((event) {
    // Calcular magnitude do movimento
    final magnitude = sqrt(
      event.x * event.x + 
      event.y * event.y + 
      event.z * event.z
    );
    
    // Se magnitude > threshold, dispositivo está se movendo
    _isMoving = magnitude > 0.5;
  });
}

// Ajustar intervalo baseado em movimento
int _getIntervalBasedOnMotion() {
  if (_isMoving) {
    return locationUpdateIntervalSeconds; // 10 min em movimento
  } else {
    return locationUpdateIntervalSecondsStationary; // 30 min parado
  }
}
```

**Economia estimada:** 30-50% quando parado

---

### 8. 🔋 **MODO ECONOMIA DE BATERIA** (Impacto: ALTO | Dificuldade: MÉDIA)

**Problema:** Sem opção para usuário economizar bateria quando necessário.

**Solução:** Adicionar modo de economia na UI.

**Implementação:**

```dart
// Adicionar em SharedPreferences
enum BatteryMode {
  normal,    // 10 min, precisão balanced
  economy,   // 30 min, precisão low
  extreme,   // 1 hora, precisão low, apenas quando movimento detectado
}

// Em home_screen.dart, adicionar switch:
SwitchListTile(
  title: Text('Modo Economia de Bateria'),
  subtitle: Text('Aumenta intervalo e reduz precisão'),
  value: _batteryMode == BatteryMode.economy,
  onChanged: (value) {
    setState(() {
      _batteryMode = value ? BatteryMode.economy : BatteryMode.normal;
    });
    _saveBatteryMode(_batteryMode);
  },
)

// Aplicar configurações baseadas no modo
int _getIntervalForBatteryMode() {
  switch (_batteryMode) {
    case BatteryMode.economy:
      return 1800; // 30 min
    case BatteryMode.extreme:
      return 3600; // 1 hora
    default:
      return 600; // 10 min
  }
}

LocationAccuracy _getAccuracyForBatteryMode() {
  switch (_batteryMode) {
    case BatteryMode.economy:
    case BatteryMode.extreme:
      return LocationAccuracy.low;
    default:
      return LocationAccuracy.balanced;
  }
}
```

**Economia estimada:** 40-60% no modo economia

---

## 📋 Resumo de Implementação Recomendada

### **Fase 1 - Implementação Rápida (1-2 horas):**
1. ✅ Reduzir precisão para `LocationAccuracy.balanced`
2. ✅ Reduzir timeout de 20s para 10s
3. ✅ Reduzir frequência de atualização de notificação (2 min ou remover)
4. ✅ Filtrar localizações duplicadas (< 10m)

**Economia total estimada:** 40-60% de bateria

### **Fase 2 - Implementação Média (3-4 horas):**
5. ✅ Aumentar intervalo quando parado (detecção por velocidade)
6. ✅ Modo noturno (intervalo maior à noite)

**Economia adicional estimada:** 20-30% de bateria

### **Fase 3 - Implementação Avançada (1-2 dias):**
7. ✅ Detecção de movimento inteligente (acelerômetro)
8. ✅ Modo economia de bateria na UI

**Economia adicional estimada:** 30-50% de bateria

---

## 🎯 Priorização

**MAIOR IMPACTO / MENOR ESFORÇO:**
1. Reduzir precisão GPS (5 min)
2. Filtrar duplicatas (15 min)
3. Reduzir timeout (1 min)
4. Reduzir frequência de notificação (5 min)

**Total: ~30 minutos de trabalho para 40-60% de economia!**

---

## ⚠️ Considerações

- **Precisão vs Bateria:** Reduzir precisão pode afetar qualidade dos dados
- **Intervalo vs Rastreamento:** Intervalos maiores podem perder eventos importantes
- **Teste:** Sempre testar em dispositivo real para medir impacto real
- **Feedback do usuário:** Permitir que usuário escolha entre precisão e bateria

---

## 📊 Métricas para Monitorar

Após implementar, monitorar:
- Tempo de bateria do dispositivo
- Número de localizações capturadas/dia
- Precisão média das localizações
- Taxa de sucesso de envio para API
