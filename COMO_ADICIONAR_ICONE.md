# Como Adicionar o Ícone do App

## Opção 1: Usando Flutter Launcher Icons (Recomendado)

### Passo 1: Instalar o plugin
```bash
flutter pub add --dev flutter_launcher_icons
```

### Passo 2: Adicionar configuração no pubspec.yaml
Adicione no final do arquivo `pubspec.yaml`:

```yaml
flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/icon/icon.png"
  adaptive_icon_background: "#000000"
  adaptive_icon_foreground: "assets/icon/icon.png"
```

### Passo 3: Preparar a imagem
1. Crie a pasta `assets/icon/` na raiz do projeto
2. Salve o logo CONSULTOMAQ como `icon.png` nesta pasta
3. A imagem deve ser:
   - Formato: PNG
   - Tamanho recomendado: 1024x1024 pixels
   - Fundo transparente (se possível)
   - Ou fundo preto (como no logo)

### Passo 4: Gerar os ícones
```bash
flutter pub run flutter_launcher_icons
```

## Opção 2: Manual (Substituir ícones existentes)

### Passo 1: Preparar as imagens
Você precisa criar ícones nos seguintes tamanhos:

- **mdpi**: 48x48 pixels
- **hdpi**: 72x72 pixels
- **xhdpi**: 96x96 pixels
- **xxhdpi**: 144x144 pixels
- **xxxhdpi**: 192x192 pixels

E também ícones adaptativos (Android 8.0+):
- **foreground**: 108x108 pixels (parte central do logo)
- **background**: 108x108 pixels (fundo, pode ser preto)

### Passo 2: Substituir os arquivos
Substitua os arquivos em:
```
android/app/src/main/res/mipmap-mdpi/ic_launcher.png
android/app/src/main/res/mipmap-hdpi/ic_launcher.png
android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
```

E para ícones adaptativos:
```
android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png
android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png
android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png
android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png
android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png

android/app/src/main/res/mipmap-mdpi/ic_launcher_background.png
android/app/src/main/res/mipmap-hdpi/ic_launcher_background.png
android/app/src/main/res/mipmap-xhdpi/ic_launcher_background.png
android/app/src/main/res/mipmap-xxhdpi/ic_launcher_background.png
android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_background.png
```

## Opção 3: Usar Ferramenta Online

1. Acesse: https://www.appicon.co/ ou https://icon.kitchen/
2. Faça upload do logo CONSULTOMAQ
3. Baixe os ícones gerados
4. Extraia e copie para as pastas mipmap-* correspondentes

## Após Adicionar o Ícone

1. Limpe o build:
   ```bash
   flutter clean
   ```

2. Recompile o APK:
   ```bash
   flutter build apk --debug
   ```

3. Desinstale a versão antiga do app no dispositivo

4. Instale a nova versão com o ícone atualizado

## Dica

Se você tem apenas uma imagem grande do logo, use uma ferramenta online como:
- https://www.iloveimg.com/resize-image (para redimensionar)
- https://www.remove.bg/ (para remover fundo se necessário)

Ou use o GIMP/Photoshop para criar as versões em diferentes tamanhos.





