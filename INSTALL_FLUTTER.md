# Instalação do Flutter no WSL2

## Opção 1: Instalação via Snap (Recomendado)

```bash
sudo snap install flutter --classic
```

Após a instalação, adicione ao PATH:
```bash
echo 'export PATH="/snap/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

## Opção 2: Instalação Manual

1. Baixe o Flutter SDK:
```bash
cd ~
git clone https://github.com/flutter/flutter.git -b stable
```

2. Adicione ao PATH:
```bash
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

3. Execute o setup:
```bash
flutter doctor
```

## Opção 3: Usar Flutter do Windows (se já instalado)

Se você já tem Flutter instalado no Windows, pode acessá-lo do WSL:

```bash
# Adicione ao ~/.bashrc
echo 'export PATH="/mnt/c/Users/$USER/AppData/Local/Android/flutter/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

Ou ajuste o caminho conforme sua instalação do Windows.

## Verificação

Após instalar, verifique:
```bash
flutter --version
flutter doctor
```

## Próximos Passos

Depois de instalar o Flutter:

1. Instale as dependências:
```bash
cd /home/willian/tracker_consultomaq
flutter pub get
```

2. Execute o app:
```bash
flutter run
```

## Nota sobre Android no WSL

Para desenvolver Android no WSL, você precisará:
- Android Studio instalado (pode ser no Windows)
- Android SDK configurado
- Emulador Android ou dispositivo físico conectado

Ou use o Flutter do Windows diretamente se preferir.









