#!/bin/bash

# Script para instalar e configurar Android SDK no WSL2
# Uso: bash setup_android_sdk.sh

set -e

echo "=========================================="
echo "🔧 Configurando Android SDK para Flutter"
echo "=========================================="
echo ""

# Verificar e instalar Java
echo "☕ Verificando Java..."
if ! command -v java &> /dev/null; then
    echo "📦 Java não encontrado. Instalando OpenJDK 17..."
    sudo apt update
    sudo apt install -y openjdk-17-jdk
    export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
    echo "✅ Java instalado"
else
    echo "✅ Java já está instalado"
    JAVA_VERSION=$(java -version 2>&1 | head -n 1)
    echo "   Versão: $JAVA_VERSION"
fi

# Verificar outras dependências
echo ""
echo "📦 Verificando dependências..."
if ! command -v wget &> /dev/null; then
    echo "   Instalando wget..."
    sudo apt install -y wget
fi
if ! command -v unzip &> /dev/null; then
    echo "   Instalando unzip..."
    sudo apt install -y unzip
fi
echo "✅ Dependências OK"
echo ""

# Verificar se já está instalado
if [ -d "$HOME/android-sdk" ] && [ -f "$HOME/android-sdk/cmdline-tools/latest/bin/sdkmanager" ]; then
    echo "✅ Android SDK já está instalado em $HOME/android-sdk"
    echo ""
    read -p "Deseja reinstalar? (s/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        echo "Usando instalação existente..."
        ANDROID_HOME="$HOME/android-sdk"
    else
        echo "Removendo instalação antiga..."
        rm -rf "$HOME/android-sdk"
    fi
fi

# Criar diretório
if [ ! -d "$HOME/android-sdk" ]; then
    echo "📁 Criando diretório Android SDK..."
    mkdir -p "$HOME/android-sdk"
    cd "$HOME/android-sdk"
    
    # Baixar Command Line Tools
    echo "⬇️  Baixando Android SDK Command Line Tools..."
    wget -q --show-progress https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
    
    echo "📦 Extraindo..."
    unzip -q commandlinetools-linux-11076708_latest.zip
    
    # Organizar estrutura
    mkdir -p cmdline-tools/latest
    if [ -d "cmdline-tools" ]; then
        mv cmdline-tools/* cmdline-tools/latest/ 2>/dev/null || true
        rm -rf cmdline-tools/bin cmdline-tools/lib 2>/dev/null || true
    fi
    
    # Mover para estrutura correta
    if [ -d "bin" ]; then
        mv bin cmdline-tools/latest/ 2>/dev/null || true
    fi
    if [ -d "lib" ]; then
        mv lib cmdline-tools/latest/ 2>/dev/null || true
    fi
    
    rm -f commandlinetools-linux-11076708_latest.zip
    
    echo "✅ Command Line Tools instalado"
fi

ANDROID_HOME="$HOME/android-sdk"

# Configurar variáveis de ambiente
echo ""
echo "🔧 Configurando variáveis de ambiente..."

# Verificar se já está no .bashrc
if ! grep -q "ANDROID_HOME" ~/.bashrc 2>/dev/null; then
    echo "" >> ~/.bashrc
    echo "# Android SDK" >> ~/.bashrc
    echo "export ANDROID_HOME=\"\$HOME/android-sdk\"" >> ~/.bashrc
    echo "export PATH=\"\$ANDROID_HOME/cmdline-tools/latest/bin:\$PATH\"" >> ~/.bashrc
    echo "export PATH=\"\$ANDROID_HOME/platform-tools:\$PATH\"" >> ~/.bashrc
    echo "export PATH=\"\$ANDROID_HOME/tools:\$PATH\"" >> ~/.bashrc
    echo "✅ Variáveis adicionadas ao ~/.bashrc"
else
    echo "⚠️  Variáveis já existem no ~/.bashrc"
fi

# Carregar variáveis na sessão atual
export ANDROID_HOME="$HOME/android-sdk"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
export PATH="$ANDROID_HOME/platform-tools:$PATH"
export PATH="$ANDROID_HOME/tools:$PATH"

# Aceitar licenças
echo ""
echo "📝 Aceitando licenças do Android SDK..."
yes | sdkmanager --licenses > /dev/null 2>&1 || {
    echo "⚠️  Não foi possível aceitar licenças automaticamente"
    echo "   Execute manualmente: sdkmanager --licenses"
}

# Instalar componentes necessários
echo ""
echo "📦 Instalando componentes do Android SDK..."
echo "   Isso pode levar alguns minutos..."

# Flutter requer Android SDK 36 e BuildTools 28.0.3
sdkmanager --install \
    "platform-tools" \
    "platforms;android-36" \
    "platforms;android-35" \
    "platforms;android-34" \
    "build-tools;28.0.3" \
    "build-tools;34.0.0" \
    "build-tools;33.0.2" \
    "cmdline-tools;latest" \
    "tools" \
    || {
    echo "❌ Erro ao instalar componentes"
    echo "   Tente executar manualmente:"
    echo "   sdkmanager --install platform-tools platforms;android-36 build-tools;28.0.3"
    exit 1
}

# Configurar no Flutter
echo ""
echo "🔧 Configurando Flutter para usar Android SDK..."
flutter config --android-sdk "$ANDROID_HOME"

# Verificar instalação
echo ""
echo "=========================================="
echo "✅ Instalação concluída!"
echo "=========================================="
echo ""
echo "📋 Próximos passos:"
echo ""
echo "1. Recarregue o terminal ou execute:"
echo "   source ~/.bashrc"
echo ""
echo "2. Verifique a instalação:"
echo "   flutter doctor"
echo ""
echo "3. Se ainda houver problemas, verifique:"
echo "   echo \$ANDROID_HOME"
echo "   which sdkmanager"
echo ""
echo "4. Para compilar o app:"
echo "   flutter build apk --release"
echo ""
