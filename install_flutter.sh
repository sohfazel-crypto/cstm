#!/bin/bash

echo "🚀 Instalando Flutter no WSL2..."

# Verificar se já está instalado
if command -v flutter &> /dev/null; then
    echo "✅ Flutter já está instalado!"
    flutter --version
    exit 0
fi

# Tentar instalar via snap
if command -v snap &> /dev/null; then
    echo "📦 Instalando via Snap..."
    sudo snap install flutter --classic
    
    if [ $? -eq 0 ]; then
        echo 'export PATH="/snap/bin:$PATH"' >> ~/.bashrc
        export PATH="/snap/bin:$PATH"
        echo "✅ Flutter instalado via Snap!"
        flutter --version
        exit 0
    fi
fi

# Instalação manual
echo "📥 Instalando manualmente..."
cd ~
if [ ! -d "flutter" ]; then
    git clone https://github.com/flutter/flutter.git -b stable
fi

echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/flutter/bin:$PATH"

echo "✅ Flutter instalado!"
echo "📋 Execute: source ~/.bashrc"
echo "📋 Depois: flutter doctor"
