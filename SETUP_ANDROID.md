# Configuração do Android SDK para WSL2

## Status Atual
✅ Flutter instalado (3.38.5)
✅ Dependências instaladas
❌ Android SDK não configurado

## Opções para Desenvolver Android

### Opção 1: Usar Android SDK do Windows (Recomendado)

Se você tem Android Studio instalado no Windows:

1. Encontre o caminho do Android SDK no Windows (geralmente):
   - `C:\Users\SEU_USUARIO\AppData\Local\Android\Sdk`

2. Configure no Flutter:
```bash
flutter config --android-sdk /mnt/c/Users/SEU_USUARIO/AppData/Local/Android/Sdk
```

3. Verifique:
```bash
flutter doctor
```

### Opção 2: Instalar Android SDK no WSL

1. Instale o Android SDK Command Line Tools:
```bash
cd ~
mkdir -p android-sdk
cd android-sdk
wget https://dl.google.com/android/repository/commandlinetools-linux-9477386_latest.zip
unzip commandlinetools-linux-9477386_latest.zip
mkdir -p cmdline-tools/latest
mv cmdline-tools/* cmdline-tools/latest/ 2>/dev/null || true
```

2. Configure variáveis de ambiente:
```bash
echo 'export ANDROID_HOME="$HOME/android-sdk"' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/platform-tools:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

3. Instale componentes:
```bash
sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"
```

4. Configure no Flutter:
```bash
flutter config --android-sdk $ANDROID_HOME
```

### Opção 3: Usar Dispositivo Físico Android

1. Conecte seu dispositivo Android via USB
2. Ative "Depuração USB" nas opções de desenvolvedor
3. Verifique conexão:
```bash
adb devices
```

4. Se não funcionar, instale adb no WSL:
```bash
sudo apt update
sudo apt install android-tools-adb
```

### Opção 4: Usar Android Studio no Windows

1. Instale Android Studio no Windows
2. Configure o SDK através do Android Studio
3. Use o caminho do SDK no WSL conforme Opção 1

## Verificação

Após configurar, verifique:
```bash
flutter doctor
flutter devices
```

## Executar o App

Quando o Android SDK estiver configurado:

```bash
# Listar dispositivos/emuladores
flutter devices

# Executar no dispositivo
flutter run

# Ou especificar dispositivo
flutter run -d <device-id>
```

## Notas Importantes

- No WSL2, você pode acessar arquivos do Windows via `/mnt/c/`
- Emuladores Android podem ter problemas de performance no WSL2
- Recomenda-se usar dispositivo físico ou emulador no Windows
- O app precisa ser testado em dispositivo/emulador Android real

## Próximos Passos

1. Configure o Android SDK (escolha uma das opções acima)
2. Execute `flutter doctor` para verificar
3. Conecte um dispositivo ou inicie um emulador
4. Execute `flutter run` para testar o app









