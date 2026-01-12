#!/bin/bash

# Script para desinstalar e reinstalar o app (resolve problema de certificado diferente)

echo "=========================================="
echo "🔄 Reinstalando Tracker Consultomaq"
echo "=========================================="
echo ""

PACKAGE_NAME="com.consultomaq.tracker"
APK_PATH="build/app/outputs/flutter-apk/app-release.apk"

# Verificar se dispositivo está conectado
echo "📱 Verificando dispositivos conectados..."
DEVICES=$(adb devices | grep -v "List" | grep "device" | wc -l)

if [ "$DEVICES" -eq 0 ]; then
    echo "❌ Nenhum dispositivo Android conectado!"
    echo ""
    echo "Conecte um dispositivo via USB e:"
    echo "1. Ative 'Depuração USB' nas opções de desenvolvedor"
    echo "2. Execute este script novamente"
    exit 1
fi

echo "✅ Dispositivo conectado"
echo ""

# Verificar se APK existe
if [ ! -f "$APK_PATH" ]; then
    echo "❌ APK não encontrado: $APK_PATH"
    echo ""
    echo "Compile o app primeiro:"
    echo "  flutter build apk --release"
    exit 1
fi

# Desinstalar app antigo
echo "🗑️  Desinstalando app antigo..."
adb uninstall "$PACKAGE_NAME" 2>/dev/null

if [ $? -eq 0 ]; then
    echo "✅ App desinstalado"
else
    echo "⚠️  App não estava instalado ou erro ao desinstalar"
fi

echo ""

# Instalar novo APK
echo "📦 Instalando novo APK..."
adb install "$APK_PATH"

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✅ App instalado com sucesso!"
    echo "=========================================="
    echo ""
    echo "O app foi reinstalado e deve funcionar normalmente."
else
    echo ""
    echo "❌ Erro ao instalar APK"
    echo ""
    echo "Tente instalar manualmente:"
    echo "  adb install $APK_PATH"
    exit 1
fi
