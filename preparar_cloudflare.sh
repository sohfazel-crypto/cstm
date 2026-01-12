#!/bin/bash

# Script para preparar arquivos para deploy no Cloudflare Pages

echo "=========================================="
echo "☁️  Preparando deploy para Cloudflare"
echo "=========================================="
echo ""

# Verificar se APK existe
APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
if [ ! -f "$APK_PATH" ]; then
    echo "❌ APK não encontrado: $APK_PATH"
    echo ""
    echo "Compile o app primeiro:"
    echo "  flutter build apk --release"
    exit 1
fi

# Ler versão do pubspec.yaml
VERSION=$(grep "^version:" pubspec.yaml | sed 's/version: //')
VERSION_NAME=$(echo $VERSION | cut -d'+' -f1)
VERSION_CODE=$(echo $VERSION | cut -d'+' -f2)

echo "📦 Versão: $VERSION_NAME (Build $VERSION_CODE)"
echo ""

# Criar pasta cloudflare se não existir
mkdir -p cloudflare

# Copiar APK
echo "📥 Copiando APK..."
cp "$APK_PATH" cloudflare/app-release.apk
APK_SIZE=$(du -h cloudflare/app-release.apk | cut -f1)
echo "✅ APK copiado ($APK_SIZE)"
echo ""

# Atualizar versão no index.html
echo "🔄 Atualizando versão no index.html..."
sed -i "s/Versão [0-9.]* (Build [0-9]*)/Versão $VERSION_NAME (Build $VERSION_CODE)/" cloudflare/index.html
sed -i "s/Tamanho: ~[0-9.]* [KMGT]B/Tamanho: ~$APK_SIZE/" cloudflare/index.html
echo "✅ Versão atualizada"
echo ""

# Listar arquivos
echo "📁 Arquivos na pasta cloudflare/:"
ls -lh cloudflare/ | grep -v "^total"
echo ""

echo "=========================================="
echo "✅ Preparação concluída!"
echo "=========================================="
echo ""
echo "📋 Próximos passos:"
echo ""
echo "1. Acesse: https://dash.cloudflare.com"
echo "2. Vá em Pages → Create a project"
echo "3. Faça upload da pasta cloudflare/"
echo "4. Ou conecte seu repositório Git"
echo ""
echo "📖 Veja instruções completas em: cloudflare/README.md"
echo ""
