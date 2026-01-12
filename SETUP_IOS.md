# 📱 Guia Completo: Rodar App no iOS

## ⚠️ Requisitos Importantes

### 1. Hardware e Software
- ✅ **Mac com macOS** (obrigatório - não funciona no Windows/Linux)
- ✅ **Xcode** instalado (via App Store)
- ✅ **CocoaPods** instalado
- ✅ **Conta de Desenvolvedor Apple** (gratuita ou paga)

### 2. Verificar Instalação

```bash
# Verificar Flutter
flutter doctor

# Verificar Xcode
xcodebuild -version

# Verificar CocoaPods
pod --version
```

---

## 🚀 Passo a Passo

### Passo 1: Criar Projeto iOS

Se a pasta `ios/` não existir, o Flutter criará automaticamente:

```bash
# No diretório do projeto
flutter create --platforms=ios .
```

**OU** se já existe mas está desatualizado:

```bash
flutter create --platforms=ios --org com.consultomaq .
```

---

### Passo 2: Instalar Dependências iOS

```bash
cd ios
pod install
cd ..
```

Se der erro, tente:

```bash
cd ios
pod deintegrate
pod install
cd ..
```

---

### Passo 3: Configurar Permissões iOS

Edite `ios/Runner/Info.plist` e adicione:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>O app precisa de acesso à localização para rastreamento em segundo plano.</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>O app precisa de acesso contínuo à localização para rastreamento mesmo quando fechado.</string>

<key>NSLocationAlwaysUsageDescription</key>
<string>O app precisa de acesso contínuo à localização para rastreamento em segundo plano.</string>

<key>UIBackgroundModes</key>
<array>
    <string>location</string>
    <string>fetch</string>
    <string>processing</string>
</array>
```

---

### Passo 4: Configurar Background Modes

1. Abra `ios/Runner.xcworkspace` no Xcode:
   ```bash
   open ios/Runner.xcworkspace
   ```

2. No Xcode:
   - Selecione o projeto **Runner** no navegador
   - Vá em **Signing & Capabilities**
   - Clique em **+ Capability**
   - Adicione **Background Modes**
   - Marque:
     - ✅ Location updates
     - ✅ Background fetch
     - ✅ Background processing

---

### Passo 5: Configurar Signing (Certificado)

No Xcode:

1. Selecione **Runner** → **Signing & Capabilities**
2. Marque **Automatically manage signing**
3. Selecione seu **Team** (conta Apple)
4. Xcode criará automaticamente os certificados

**Para dispositivo físico:**
- Conecte iPhone/iPad via USB
- Selecione o dispositivo no Xcode
- Confie no desenvolvedor no dispositivo (Configurações → Geral → Gerenciar Certificados)

---

### Passo 6: Ajustar Código para iOS

O app tem algumas dependências específicas do Android que precisam ser ajustadas:

#### 6.1. Remover dependências Android-only

No `pubspec.yaml`, algumas dependências são Android-only:

```yaml
# Comentar ou remover temporariamente para iOS:
# android_intent_plus: ^4.0.3  # Android only
```

#### 6.2. Ajustar código que usa Platform.isAndroid

O código já tem verificações `Platform.isAndroid`, então deve funcionar, mas pode precisar de ajustes.

---

### Passo 7: Compilar e Executar

#### Opção A: Via Xcode (Recomendado)

1. Abra `ios/Runner.xcworkspace` no Xcode
2. Selecione um simulador ou dispositivo físico
3. Clique em **Run** (▶️) ou pressione `Cmd + R`

#### Opção B: Via Flutter CLI

```bash
# Listar dispositivos disponíveis
flutter devices

# Executar no simulador
flutter run -d "iPhone Simulator"

# OU executar em dispositivo físico
flutter run -d "00008030-001A..."  # ID do seu dispositivo
```

#### Opção C: Build para distribuição

```bash
# Build para desenvolvimento
flutter build ios --debug

# Build para release (requer certificado de distribuição)
flutter build ios --release
```

---

## 🔧 Configurações Adicionais

### Configurar Bundle Identifier

Edite `ios/Runner.xcodeproj/project.pbxproj` ou via Xcode:

- **Bundle Identifier**: `com.consultomaq.tracker`
- **Version**: `1.0.19`
- **Build**: `19`

### Configurar Deployment Target

No Xcode:
- **Deployment Target**: iOS 12.0 ou superior (recomendado iOS 14.0+)

---

## ⚠️ Limitações e Diferenças iOS vs Android

### 1. Background Location no iOS

**iOS é mais restritivo que Android:**

- ✅ Permite rastreamento em segundo plano, mas com limitações
- ⚠️ iOS pode pausar o app se não houver movimento significativo
- ⚠️ Requer permissão "Always" do usuário
- ⚠️ Usuário pode revogar permissão a qualquer momento

### 2. Foreground Service

iOS não tem "Foreground Service" como Android. Use:
- **Background Location Updates** (via CoreLocation)
- **Background Fetch** (executa periodicamente)

### 3. Notificações

iOS tem sistema de notificações diferente:
- Requer permissão explícita
- Diferentes tipos de notificações
- Pode ser mais restritivo

### 4. Auto-start no Boot

iOS **NÃO permite** apps iniciarem automaticamente após boot (por segurança).

### 5. Otimização de Bateria

iOS gerencia automaticamente - não há configuração manual como Android.

---

## 🐛 Problemas Comuns

### Erro: "No iOS development certificate found"

**Solução:**
1. Abra Xcode
2. Vá em **Preferences** → **Accounts**
3. Adicione sua conta Apple
4. Clique em **Download Manual Profiles**

### Erro: "Pod install failed"

**Solução:**
```bash
cd ios
rm -rf Pods Podfile.lock
pod cache clean --all
pod install
cd ..
```

### Erro: "Signing for Runner requires a development team"

**Solução:**
1. Abra `ios/Runner.xcworkspace` no Xcode
2. Selecione **Runner** → **Signing & Capabilities**
3. Selecione seu **Team**
4. Marque **Automatically manage signing**

### App não captura localização em background

**Solução:**
1. Verifique se adicionou `UIBackgroundModes` no Info.plist
2. Verifique se usuário concedeu permissão "Always"
3. Verifique se Background Modes está habilitado no Xcode

### Erro: "Command PhaseScriptExecution failed"

**Solução:**
```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter clean
flutter pub get
```

---

## 📋 Checklist de Configuração iOS

- [ ] macOS instalado
- [ ] Xcode instalado e atualizado
- [ ] CocoaPods instalado (`sudo gem install cocoapods`)
- [ ] Conta Apple Developer configurada
- [ ] Pasta `ios/` criada (`flutter create --platforms=ios .`)
- [ ] Dependências instaladas (`pod install`)
- [ ] Permissões configuradas no `Info.plist`
- [ ] Background Modes habilitado no Xcode
- [ ] Signing configurado no Xcode
- [ ] Bundle Identifier configurado
- [ ] Deployment Target configurado (iOS 12.0+)
- [ ] Código ajustado para iOS (remover dependências Android-only)

---

## 🚀 Executar

Após configurar tudo:

```bash
# Verificar dispositivos
flutter devices

# Executar
flutter run
```

---

## 📱 Testar em Dispositivo Físico

1. Conecte iPhone/iPad via USB
2. No dispositivo: **Configurações** → **Geral** → **Gerenciar Certificados** → Confiar
3. No Xcode, selecione o dispositivo
4. Execute: `flutter run -d <device-id>`

---

## 📦 Build para App Store

```bash
# Build para App Store
flutter build ios --release

# Abrir no Xcode para arquivar
open ios/Runner.xcworkspace

# No Xcode: Product → Archive
# Depois: Distribute App → App Store Connect
```

---

## ⚠️ Notas Importantes

1. **iOS é mais restritivo** que Android para background location
2. **Requer permissão "Always"** do usuário (não apenas "While Using")
3. **Não permite auto-start** após boot
4. **Pode pausar** rastreamento se dispositivo não se mover
5. **Teste sempre em dispositivo físico** - simulador tem limitações

---

## 🔗 Recursos

- [Flutter iOS Setup](https://docs.flutter.dev/get-started/install/macos#ios-setup)
- [Xcode Download](https://developer.apple.com/xcode/)
- [Apple Developer](https://developer.apple.com/)

---

**Status atual do projeto:** Focado em Android, mas código Flutter é compatível com iOS após configuração adequada.
