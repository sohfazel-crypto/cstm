# 🍎 iOS no Windows - Guia Completo

## ⚠️ Limitação Importante

**iOS NÃO pode ser compilado no Windows.**

iOS requer:
- ✅ **macOS** (obrigatório - não funciona no Windows)
- ✅ **Xcode** (só funciona no macOS)
- ✅ **CocoaPods** (requer macOS)

**Não há como contornar isso** - é uma limitação da Apple.

---

## 🔄 Opções Disponíveis no Windows

### Opção 1: Preparar Projeto Agora, Compilar Depois no Mac ✅

Você pode preparar tudo no Windows e compilar quando tiver acesso a um Mac:

```bash
# No WSL2 ou PowerShell
bash preparar_ios.sh
```

Isso criará:
- ✅ Pasta `ios/` com estrutura completa
- ✅ Configurações básicas
- ✅ Arquivos necessários
- ⚠️ Mas **não compilará** (requer Mac)

**Vantagens:**
- Pode preparar tudo agora
- Commita no Git
- Compila depois quando tiver Mac

---

### Opção 2: Usar Serviços de Build na Nuvem (Recomendado) 🚀

Serviços que compilam iOS na nuvem (funcionam do Windows):

#### 2.1. Codemagic (Mais Popular)

1. **Criar conta:** https://codemagic.io
2. **Conectar repositório Git** (GitHub/GitLab/Bitbucket)
3. **Configurar workflow:**
   ```yaml
   workflows:
     ios-workflow:
       name: iOS Workflow
       max_build_duration: 120
       instance_type: mac_mini_m1
       integrations:
         app_store_connect: codemagic
       environment:
         flutter: stable
         xcode: latest
       scripts:
         - name: Get dependencies
           script: |
             flutter pub get
         - name: Build iOS
           script: |
             flutter build ios --release --no-codesign
       artifacts:
         - build/ios/ipa/*.ipa
   ```
4. **Build automático** a cada push

**Preço:** Plano gratuito disponível (500 minutos/mês)

#### 2.2. AppCircle

1. **Criar conta:** https://appcircle.io
2. **Conectar repositório**
3. **Configurar build iOS**
4. **Build automático**

**Preço:** Plano gratuito disponível

#### 2.3. Bitrise

1. **Criar conta:** https://www.bitrise.io
2. **Conectar repositório**
3. **Usar template iOS**
4. **Build automático**

**Preço:** Plano gratuito disponível (200 builds/mês)

#### 2.4. GitHub Actions (Gratuito)

Se seu projeto está no GitHub:

1. **Criar workflow:** `.github/workflows/ios.yml`
2. **Usar runner macOS** (gratuito para repositórios públicos)
3. **Build automático**

**Preço:** Gratuito para repositórios públicos

---

### Opção 3: Mac Remoto / Virtualizado

#### 3.1. MacStadium / MacInCloud (Mac na Nuvem)

Serviços que alugam Mac na nuvem:
- **MacStadium** - https://www.macstadium.com
- **MacInCloud** - https://www.macincloud.com
- **AWS EC2 Mac** - https://aws.amazon.com/ec2/instance-types/mac/

**Preço:** ~$20-50/mês

#### 3.2. Hackintosh (Não Recomendado)

⚠️ **NÃO RECOMENDADO:**
- Violação de termos da Apple
- Instável e problemático
- Pode não funcionar com Xcode
- Risco legal

---

### Opção 4: Usar Mac de Alguém / Amigo

Se você conhece alguém com Mac:

1. **Preparar projeto no Windows** (commitar no Git)
2. **Pedir para clonar no Mac**
3. **Compilar no Mac**
4. **Baixar o IPA gerado**

---

## 📋 Passo a Passo: Preparar no Windows

### 1. Preparar Estrutura iOS

```bash
# No WSL2 ou Git Bash
cd /caminho/do/projeto
bash preparar_ios.sh
```

Isso criará a pasta `ios/` com tudo necessário.

### 2. Ajustar Configurações

Edite `ios/Runner/Info.plist` e adicione permissões (será criado pelo Flutter):

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>O app precisa de acesso à localização para rastreamento.</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>O app precisa de acesso contínuo à localização para rastreamento em segundo plano.</string>

<key>UIBackgroundModes</key>
<array>
    <string>location</string>
    <string>fetch</string>
</array>
```

### 3. Commitar no Git

```bash
git add ios/
git commit -m "Adicionar suporte iOS"
git push
```

### 4. Usar Serviço de Build na Nuvem

Configure Codemagic, AppCircle ou GitHub Actions para compilar automaticamente.

---

## 🚀 Configurar GitHub Actions (Gratuito)

Crie `.github/workflows/ios.yml`:

```yaml
name: Build iOS

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]

jobs:
  build-ios:
    runs-on: macos-latest
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Setup Flutter
      uses: subosito/flutter-action@v2
      with:
        flutter-version: '3.38.6'
        channel: 'stable'
    
    - name: Install dependencies
      run: |
        flutter pub get
        cd ios
        pod install
        cd ..
    
    - name: Build iOS
      run: |
        flutter build ios --release --no-codesign
    
    - name: Upload artifacts
      uses: actions/upload-artifact@v3
      with:
        name: ios-build
        path: build/ios/ipa/*.ipa
```

**Vantagens:**
- ✅ Gratuito para repositórios públicos
- ✅ Build automático
- ✅ Funciona do Windows
- ✅ Sem necessidade de Mac

---

## 🔧 Configurar Codemagic (Mais Fácil)

1. **Acesse:** https://codemagic.io/signup
2. **Conecte seu repositório** (GitHub/GitLab/Bitbucket)
3. **Selecione o projeto**
4. **Escolha template "Flutter iOS"**
5. **Configure:**
   - Flutter version: 3.38.6
   - Xcode version: latest
6. **Salve e faça build**

**Vantagens:**
- ✅ Interface visual simples
- ✅ Configuração automática
- ✅ Plano gratuito disponível
- ✅ Builds rápidos

---

## 📱 Quando Tiver Acesso a um Mac

Se você conseguir acesso a um Mac (físico ou na nuvem):

1. **Clone o projeto:**
   ```bash
   git clone seu-repositorio
   cd tracker_consultomaq
   ```

2. **Instale dependências:**
   ```bash
   # Instalar CocoaPods
   sudo gem install cocoapods
   
   # Instalar dependências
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
   - Team (conta Apple)
   - Bundle Identifier

5. **Execute:**
   ```bash
   flutter run
   ```

---

## 🎯 Recomendação para Windows

### Para Desenvolvimento/Testes:

1. ✅ **Preparar projeto agora** (`bash preparar_ios.sh`)
2. ✅ **Usar Codemagic ou GitHub Actions** para builds
3. ✅ **Testar em simulador** via serviço na nuvem
4. ✅ **Baixar IPA** gerado

### Para Produção:

1. ✅ **Usar App Store Connect** (requer conta Apple Developer)
2. ✅ **TestFlight** para testes beta
3. ✅ **CI/CD automático** via Codemagic/GitHub Actions

---

## 💰 Custos

| Opção | Custo | Dificuldade |
|-------|-------|-------------|
| **GitHub Actions** | Gratuito (público) | Média |
| **Codemagic** | Gratuito (500 min/mês) | Fácil |
| **AppCircle** | Gratuito (limitado) | Fácil |
| **Mac na Nuvem** | $20-50/mês | Média |
| **Apple Developer** | $99/ano | Necessário para App Store |

---

## 📖 Próximos Passos

1. **Agora (Windows):**
   ```bash
   bash preparar_ios.sh
   git add ios/
   git commit -m "Adicionar suporte iOS"
   git push
   ```

2. **Configurar CI/CD:**
   - Escolha Codemagic, GitHub Actions ou AppCircle
   - Configure build automático
   - Faça primeiro build

3. **Testar:**
   - Baixe o IPA gerado
   - Teste em dispositivo iOS (via TestFlight)

---

## ⚠️ Limitações iOS vs Android

Lembre-se que iOS tem limitações:

- ❌ **Não permite auto-start** após boot
- ⚠️ **Background location mais restritivo**
- ⚠️ **Requer permissão "Always"** (mais difícil)
- ⚠️ **Pode pausar** se não houver movimento
- ⚠️ **Requer conta Apple Developer** ($99/ano) para distribuição

---

## 🆘 Precisa de Ajuda?

- **Codemagic Docs:** https://docs.codemagic.io
- **GitHub Actions:** https://docs.github.com/en/actions
- **Flutter iOS:** https://docs.flutter.dev/deployment/ios

---

**Resumo:** No Windows, você pode preparar tudo e usar serviços na nuvem para compilar iOS sem precisar de Mac físico.
