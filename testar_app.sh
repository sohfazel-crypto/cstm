#!/bin/bash

echo "📱 Verificando conexão do dispositivo..."
echo ""

# Verificar se ADB está funcionando
if ! command -v adb &> /dev/null; then
    echo "❌ ADB não encontrado. Instale: sudo apt install android-tools-adb"
    exit 1
fi

# Reiniciar ADB
echo "🔄 Reiniciando ADB..."
adb kill-server
sleep 2
adb start-server
sleep 2

# Verificar dispositivos
echo "🔍 Verificando dispositivos conectados..."
DEVICES=$(adb devices | grep -v "List of devices" | grep "device$" | wc -l)

if [ "$DEVICES" -eq 0 ]; then
    echo ""
    echo "❌ Nenhum dispositivo encontrado!"
    echo ""
    echo "📋 Verifique:"
    echo "   1. USB está conectado?"
    echo "   2. Depuração USB está ativa? (Configurações > Opções do desenvolvedor)"
    echo "   3. Modo de transferência está em 'Transferência de arquivos'?"
    echo "   4. Popup de autorização apareceu? (aceite no celular)"
    echo ""
    echo "🔄 Tentando novamente em 5 segundos..."
    sleep 5
    adb devices
    echo ""
    
    if [ "$(adb devices | grep -v 'List of devices' | grep 'device$' | wc -l)" -eq 0 ]; then
        echo "❌ Ainda não encontrado. Verifique a conexão USB."
        exit 1
    fi
fi

echo ""
echo "✅ Dispositivo encontrado!"
echo ""
echo "🚀 Executando app no dispositivo..."
echo ""

cd /home/willian/tracker_consultomaq
flutter run






