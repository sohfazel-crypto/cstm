# 🚀 Solução Rápida: Android SDK não encontrado

## ❌ Erro
```
[!] No Android SDK found. Try setting the ANDROID_HOME environment variable.
```

## ✅ Solução Rápida (WSL2)

### Opção 1: Script Automático (Recomendado)

Execute o script de instalação:

```bash
cd /home/fazel/tracker_consultomaq
bash setup_android_sdk.sh
```

O script irá:
- ✅ Baixar e instalar Android SDK Command Line Tools
- ✅ Configurar variáveis de ambiente (`ANDROID_HOME`, `PATH`)
- ✅ Aceitar licenças automaticamente
- ✅ Instalar componentes necessários (platform-tools, build-tools, etc.)
- ✅ Configurar Flutter para usar o SDK

**Tempo estimado:** 5-10 minutos (depende da conexão)

---

### Opção 2: Instalação Manual

Se preferir fazer manualmente:

#### 1. Instalar dependências
```bash
sudo apt update
sudo apt install -y wget unzip openjdk-17-jdk
```

#### 2. Baixar e instalar Android SDK
```bash
cd ~
mkdir -p android-sdk
cd android-sdk
wget https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
unzip commandlinetools-linux-11076708_latest.zip
mkdir -p cmdline-tools/latest
mv cmdline-tools/* cmdline-tools/latest/ 2>/dev/null || true
```

#### 3. Configurar variáveis de ambiente
```bash
echo 'export ANDROID_HOME="$HOME/android-sdk"' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/platform-tools:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

#### 4. Aceitar licenças
```bash
yes | sdkmanager --licenses
```

#### 5. Instalar componentes
```bash
sdkmanager --install \
    "platform-tools" \
    "platforms;android-34" \
    "build-tools;34.0.0"
```

#### 6. Configurar Flutter
```bash
flutter config --android-sdk $ANDROID_HOME
```

---

## 🔍 Verificar Instalação

Após instalar, verifique:

```bash
# Verificar variáveis de ambiente
echo $ANDROID_HOME
which sdkmanager

# Verificar Flutter
flutter doctor

# Deve mostrar:
# [✓] Android toolchain - develop for Android devices
```

---

## 🐛 Problemas Comuns

### Problema 1: "sdkmanager: command not found"

**Solução:**
```bash
export ANDROID_HOME="$HOME/android-sdk"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
source ~/.bashrc
```

### Problema 2: "Java not found"

**Solução:**
```bash
sudo apt install openjdk-17-jdk
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
```

### Problema 3: "Licenses not accepted"

**Solução:**
```bash
yes | sdkmanager --licenses
```

### Problema 4: "Flutter ainda não encontra SDK"

**Solução:**
```bash
flutter config --android-sdk $ANDROID_HOME
flutter doctor -v
```

---

## 📱 Após Configurar

Quando o Android SDK estiver configurado:

```bash
# Verificar dispositivos conectados
flutter devices

# Compilar APK
flutter build apk --release

# Ou executar no dispositivo
flutter run
```

---

## 💡 Dica

Se você tem **Android Studio instalado no Windows**, pode usar o SDK do Windows:

```bash
# Encontrar caminho do SDK no Windows (geralmente):
# C:\Users\SEU_USUARIO\AppData\Local\Android\Sdk

# Configurar no Flutter (ajuste o caminho):
flutter config --android-sdk /mnt/c/Users/SEU_USUARIO/AppData/Local/Android/Sdk
```

---

## ✅ Pronto!

Após seguir os passos acima, você poderá compilar o app:

```bash
flutter build apk --release
```

O APK será gerado em:
```
build/app/outputs/flutter-apk/app-release.apk
```
