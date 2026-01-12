# Corrigir Permissões do Android SDK

## Problema
O diretório `/usr/lib/android-sdk` não é gravável, impedindo a instalação do NDK.

## Solução 1: Dar Permissões ao Diretório (Recomendado)

Execute:

```bash
sudo chown -R $USER:$USER /usr/lib/android-sdk
sudo chmod -R 755 /usr/lib/android-sdk
```

Depois tente compilar novamente:
```bash
flutter build apk --debug
```

## Solução 2: Usar SDK em Local Próprio

1. Criar diretório próprio:
```bash
mkdir -p ~/android-sdk
```

2. Copiar SDK existente (ou instalar novo):
```bash
# Copiar do sistema (se tiver espaço)
sudo cp -r /usr/lib/android-sdk/* ~/android-sdk/

# OU instalar SDK limpo em ~/android-sdk
```

3. Configurar Flutter para usar novo local:
```bash
flutter config --android-sdk ~/android-sdk
```

4. Configurar variáveis de ambiente:
```bash
echo 'export ANDROID_HOME="$HOME/android-sdk"' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"' >> ~/.bashrc
echo 'export PATH="$ANDROID_HOME/platform-tools:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

## Solução 3: Instalar NDK Manualmente

Se você não precisa do NDK, pode desabilitá-lo ou instalar manualmente com sudo:

```bash
# Instalar NDK manualmente
sudo /usr/lib/android-sdk/cmdline-tools/latest/bin/sdkmanager "ndk;28.2.13676358"
```

## Verificar

Após aplicar uma solução:

```bash
flutter doctor -v
flutter build apk --debug
```









