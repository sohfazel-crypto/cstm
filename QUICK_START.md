# 🚀 Guia Rápido - Executar o App

## Situação Atual
✅ Flutter instalado
✅ Dependências instaladas  
✅ Projeto configurado para Android
⚠️ Android SDK parcialmente configurado (faltam cmdline-tools)
❌ Nenhum dispositivo Android conectado

## Opção 1: Usar Dispositivo Físico Android (MAIS RÁPIDO) ⭐

### Passos:

1. **Conecte seu celular Android via USB**

2. **No celular, ative as Opções de Desenvolvedor:**
   - Vá em: Configurações > Sobre o telefone
   - Toque 7 vezes em "Número da compilação"
   - Volte e vá em: Configurações > Opções do desenvolvedor
   - Ative "Depuração USB"

3. **Verifique a conexão:**
```bash
adb devices
```
   - Deve aparecer seu dispositivo listado

4. **Execute o app:**
```bash
flutter run
```

## Opção 2: Completar Instalação do Android SDK

Se quiser usar emulador ou ter SDK completo:

```bash
# Baixar cmdline-tools
cd /tmp
wget https://dl.google.com/android/repository/commandlinetools-linux-9477386_latest.zip
sudo unzip commandlinetools-linux-9477386_latest.zip -d /usr/lib/android-sdk/
sudo mkdir -p /usr/lib/android-sdk/cmdline-tools/latest
sudo mv /usr/lib/android-sdk/cmdline-tools/* /usr/lib/android-sdk/cmdline-tools/latest/ 2>/dev/null || true

# Configurar variáveis
echo 'export ANDROID_HOME=/usr/lib/android-sdk' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

# Instalar componentes necessários
sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"

# Verificar
flutter doctor
```

## Opção 3: Usar Android Studio no Windows

1. Instale Android Studio no Windows
2. Configure o SDK através do Android Studio
3. No WSL, configure o caminho:
```bash
flutter config --android-sdk /mnt/c/Users/SEU_USUARIO/AppData/Local/Android/Sdk
```

## Verificar Status

```bash
# Ver dispositivos conectados
adb devices

# Ver status do Flutter
flutter doctor

# Ver dispositivos disponíveis
flutter devices
```

## Executar o App

Quando tiver dispositivo conectado:

```bash
flutter run
```

Ou especificar dispositivo:
```bash
flutter run -d <device-id>
```

## Troubleshooting

### "No devices found"
- Verifique se o USB está conectado
- Verifique se "Depuração USB" está ativa
- Tente: `adb kill-server && adb start-server && adb devices`

### "Android SDK not found"
- Execute: `flutter config --android-sdk <caminho-do-sdk>`
- Ou instale os cmdline-tools (Opção 2 acima)

### Erro de permissão ADB
- Tente: `sudo adb kill-server && sudo adb start-server`









