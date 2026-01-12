#!/bin/bash

# Script para preparar projeto iOS
# NOTA: Compilação iOS requer macOS e Xcode

echo "=========================================="
echo "🍎 Preparando Projeto iOS"
echo "=========================================="
echo ""

# Verificar se está no macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "⚠️  AVISO: Você está em $OSTYPE"
    echo ""
    echo "iOS requer macOS e Xcode para compilar."
    echo "Este script preparará o projeto, mas você precisará:"
    echo "1. Ter acesso a um Mac"
    echo "2. Ter Xcode instalado"
    echo "3. Executar este script novamente no Mac"
    echo ""
    read -p "Continuar mesmo assim? (s/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        exit 0
    fi
fi

# Verificar Flutter
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter não encontrado"
    exit 1
fi

echo "✅ Flutter encontrado"
echo ""

# Criar projeto iOS se não existir
if [ ! -d "ios" ]; then
    echo "📱 Criando projeto iOS..."
    flutter create --platforms=ios --org com.consultomaq .
    echo "✅ Projeto iOS criado"
else
    echo "✅ Pasta ios/ já existe"
    echo "🔄 Atualizando configurações iOS..."
    flutter create --platforms=ios --org com.consultomaq .
fi

echo ""

# Verificar CocoaPods
if [[ "$OSTYPE" == "darwin"* ]]; then
    if ! command -v pod &> /dev/null; then
        echo "⚠️  CocoaPods não encontrado"
        echo "   Instale com: sudo gem install cocoapods"
    else
        echo "✅ CocoaPods encontrado"
        echo ""
        echo "📦 Instalando dependências iOS..."
        cd ios
        pod install
        cd ..
        echo "✅ Dependências instaladas"
    fi
else
    echo "⚠️  CocoaPods requer macOS - será necessário instalar no Mac"
fi

echo ""
echo "=========================================="
echo "✅ Preparação concluída!"
echo "=========================================="
echo ""
echo "📋 Próximos passos:"
echo ""
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "1. Abra ios/Runner.xcworkspace no Xcode"
    echo "2. Configure Signing & Capabilities"
    echo "3. Execute: flutter run"
else
    echo "1. Transfira o projeto para um Mac"
    echo "2. Instale Xcode e CocoaPods"
    echo "3. Execute este script novamente no Mac"
    echo "4. Siga instruções em SETUP_IOS.md"
fi
echo ""
