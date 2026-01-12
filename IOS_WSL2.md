# 🍎 iOS no WSL2 - Guia Especial

## ⚠️ Limitação Importante

**iOS NÃO pode ser compilado no WSL2/Linux/Windows.**

iOS requer:
- ✅ **macOS** (obrigatório)
- ✅ **Xcode** (só funciona no macOS)
- ✅ **CocoaPods** (requer macOS)

---

## 🔄 Opções Disponíveis

### Opção 1: Preparar Projeto Agora, Compilar Depois no Mac

Você pode preparar o projeto agora e compilar depois quando tiver acesso a um Mac:

```bash
# Preparar projeto iOS (cria estrutura, mas não compila)
bash preparar_ios.sh
```

Isso criará:
- ✅ Pasta `ios/` com estrutura do projeto
- ✅ Configurações básicas
- ⚠️ Mas **não compilará** (requer Mac)

---

### Opção 2: Usar Mac Remoto / CI/CD

Se você tem acesso a:
- **Mac remoto** (via SSH)
- **GitHub Actions** com runner macOS
- **Cloud Build** (Firebase, Codemagic, etc.)

Você pode configurar CI/CD para compilar automaticamente.

---

### Opção 3: Usar Serviços de Build na Nuvem

Serviços que oferecem build iOS na nuvem:

1. **Codemagic** - https://codemagic.io
2. **AppCircle** - https://appcircle.io
3. **Bitrise** - https://www.bitrise.io
4. **GitHub Actions** (com runner macOS)

---

## 📋 Preparar Projeto para Mac

Execute no WSL2 para preparar:

```bash
# Criar estrutura iOS
bash preparar_ios.sh
```

Isso criará a pasta `ios/` que você pode:
- ✅ Commitar no Git
- ✅ Transferir para Mac
- ✅ Compilar no Mac depois

---

## 🚀 Quando Tiver Acesso a um Mac

1. **Clone/transfira o projeto para o Mac**

2. **Instale dependências:**
   ```bash
   # Instalar CocoaPods
   sudo gem install cocoapods
   
   # Instalar dependências iOS
   cd ios
   pod install
   cd ..
   ```

3. **Abra no Xcode:**
   ```bash
   open ios/Runner.xcworkspace
   ```

4. **Configure:**
   - Signing & Capabilities
   - Bundle Identifier
   - Team (conta Apple)

5. **Execute:**
   ```bash
   flutter run
   ```

---

## 🔧 Configurações que Podem ser Feitas Agora

### 1. Ajustar pubspec.yaml

Remover/comentar dependências Android-only temporariamente:

```yaml
dependencies:
  # android_intent_plus: ^4.0.3  # Comentar para iOS
```

### 2. Criar Info.plist template

Criar `ios/Runner/Info.plist` com permissões necessárias (será criado pelo `flutter create`).

---

## 📱 Testar em Simulador iOS (Requer Mac)

Quando tiver Mac:

```bash
# Listar simuladores
flutter devices

# Executar no simulador
flutter run -d "iPhone 15 Pro"
```

---

## ⚠️ Diferenças iOS vs Android

### Background Location

- **Android**: Foreground Service + Background Location
- **iOS**: Background Location Updates (mais restritivo)

### Permissões

- **Android**: Permissão "Sempre" + Otimização de bateria
- **iOS**: Permissão "Always" (mais difícil de obter)

### Auto-start

- **Android**: ✅ Possível (via BootReceiver)
- **iOS**: ❌ **NÃO permitido** (por segurança)

### Notificações

- **Android**: Foreground Service Notification
- **iOS**: Background Location Notification (diferente)

---

## 🎯 Recomendação

**Para desenvolvimento/testes iOS:**

1. Prepare o projeto agora (`bash preparar_ios.sh`)
2. Commite no Git
3. Quando tiver Mac, clone e compile
4. Ou use serviço de CI/CD na nuvem

**Para produção iOS:**

- Considere usar **App Store** para distribuição
- Ou **TestFlight** para testes beta
- Requer conta Apple Developer ($99/ano)

---

## 📖 Documentação Completa

Veja `SETUP_IOS.md` para guia completo quando tiver acesso a Mac.

---

**Status:** Projeto pode ser preparado no WSL2, mas compilação requer macOS.
