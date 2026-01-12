#!/bin/bash

echo "═══════════════════════════════════════════════════"
echo "  VERIFICANDO DISPOSITIVO ANDROID"
echo "═══════════════════════════════════════════════════"
echo ""

# Verificar se ADB está instalado
if ! command -v adb &> /dev/null; then
    echo "❌ ADB não encontrado!"
    echo "   Instale com: sudo apt install android-tools-adb"
    exit 1
fi

echo "🔄 Reiniciando ADB..."
adb kill-server 2>/dev/null
sleep 2
adb start-server
sleep 2

echo ""
echo "📱 Dispositivos conectados:"
echo "───────────────────────────────────────────────────"
adb devices -l
echo "───────────────────────────────────────────────────"
echo ""

# Verificar status
DEVICE_COUNT=$(adb devices | grep -v "List of devices" | grep -E "device|unauthorized|offline" | wc -l)
UNAUTHORIZED=$(adb devices | grep "unauthorized" | wc -l)
OFFLINE=$(adb devices | grep "offline" | wc -l)
ONLINE=$(adb devices | grep -E "\tdevice$" | wc -l)

if [ "$ONLINE" -gt 0 ]; then
    echo "✅ Dispositivo CONECTADO e AUTORIZADO!"
    echo ""
    echo "📋 Informações do dispositivo:"
    adb shell getprop ro.product.model 2>/dev/null || echo "   (Não foi possível obter)"
    adb shell getprop ro.build.version.release 2>/dev/null || echo "   (Não foi possível obter)"
    echo ""
    echo "🚀 Você pode executar: flutter run"
elif [ "$UNAUTHORIZED" -gt 0 ]; then
    echo "⚠️  Dispositivo detectado mas NÃO AUTORIZADO!"
    echo ""
    echo "📱 No seu celular:"
    echo "   1. Deve aparecer um popup pedindo autorização"
    echo "   2. Marque 'Sempre permitir deste computador'"
    echo "   3. Toque em 'Permitir' ou 'OK'"
    echo ""
    echo "🔄 Aguardando autorização..."
    sleep 5
    adb devices
elif [ "$OFFLINE" -gt 0 ]; then
    echo "⚠️  Dispositivo OFFLINE!"
    echo ""
    echo "🔧 Tente:"
    echo "   1. Desconecte e reconecte o USB"
    echo "   2. No celular, mude o modo USB para 'Transferência de arquivos'"
    echo "   3. Execute este script novamente"
elif [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "❌ NENHUM dispositivo encontrado!"
    echo ""
    echo "📋 Verifique:"
    echo "   ✅ USB está conectado?"
    echo "   ✅ Depuração USB está ativa? (Configurações > Opções do desenvolvedor)"
    echo "   ✅ Modo USB está em 'Transferência de arquivos'?"
    echo "   ✅ Cabo USB permite transferência de dados? (alguns só carregam)"
    echo ""
    echo "💡 Dica: Tente outro cabo USB ou porta USB"
fi

echo ""
echo "═══════════════════════════════════════════════════"






