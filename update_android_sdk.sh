#!/bin/bash

# Script para atualizar Android SDK para versões requeridas pelo Flutter
# Uso: bash update_android_sdk.sh

set -e

echo "=========================================="
echo "🔄 Atualizando Android SDK"
echo "=========================================="
echo ""

# Verificar se ANDROID_HOME está configurado
if [ -z "$ANDROID_HOME" ]; then
    if [ -d "$HOME/android-sdk" ]; then
        export ANDROID_HOME="$HOME/android-sdk"
        export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
        export PATH="$ANDROID_HOME/platform-tools:$PATH"
        echo "✅ ANDROID_HOME configurado: $ANDROID_HOME"
    else
        echo "❌ ANDROID_HOME não configurado e SDK não encontrado em ~/android-sdk"
        echo "   Execute primeiro: bash setup_android_sdk.sh"
        exit 1
    fi
else
    echo "✅ ANDROID_HOME: $ANDROID_HOME"
fi

# Verificar se sdkmanager está disponível
if ! command -v sdkmanager &> /dev/null; then
    export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
    if ! command -v sdkmanager &> /dev/null; then
        echo "❌ sdkmanager não encontrado"
        echo "   Execute: bash setup_android_sdk.sh"
        exit 1
    fi
fi

# Aceitar licenças
echo ""
echo "📝 Aceitando licenças do Android SDK..."
yes | sdkmanager --licenses > /dev/null 2>&1 || {
    echo "⚠️  Não foi possível aceitar licenças automaticamente"
    echo "   Execute manualmente: sdkmanager --licenses"
}

# Instalar/Atualizar componentes requeridos pelo Flutter
echo ""
echo "📦 Instalando Android SDK 36 e BuildTools 28.0.3..."
echo "   (Requeridos pelo Flutter 3.38.6)"
echo "   Isso pode levar alguns minutos..."

sdkmanager --install \
    "platform-tools" \
    "platforms;android-36" \
    "build-tools;28.0.3" \
    || {
    echo "❌ Erro ao instalar componentes"
    echo ""
    echo "Tente executar manualmente:"
    echo "  sdkmanager --install platforms;android-36"
    echo "  sdkmanager --install build-tools;28.0.3"
    exit 1
}

# Verificar instalação
echo ""
echo "🔍 Verificando instalação..."
if [ -d "$ANDROID_HOME/platforms/android-36" ]; then
    echo "✅ Android SDK 36 instalado"
else
    echo "⚠️  Android SDK 36 não encontrado"
fi

if [ -d "$ANDROID_HOME/build-tools/28.0.3" ]; then
    echo "✅ BuildTools 28.0.3 instalado"
else
    echo "⚠️  BuildTools 28.0.3 não encontrado"
fi

# Configurar Flutter
echo ""
echo "🔧 Configurando Flutter..."
flutter config --android-sdk "$ANDROID_HOME"

# Verificar com Flutter Doctor
echo ""
echo "=========================================="
echo "✅ Atualização concluída!"
echo "=========================================="
echo ""
echo "📋 Verificando com Flutter Doctor..."
echo ""
flutter doctor

echo ""
echo "✅ Pronto! Agora você pode compilar o app:"
echo "   flutter build apk --release"
echo ""
