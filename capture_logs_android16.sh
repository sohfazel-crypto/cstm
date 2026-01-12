#!/bin/bash

# Script para capturar logs do app no Android 16 quando ele crasha

echo "=========================================="
echo "🔍 CAPTURANDO LOGS - Android 16 Debug"
echo "=========================================="
echo ""
echo "Este script captura TODOS os logs relevantes:"
echo "  • Logs do Flutter"
echo "  • Logs do Android (logcat)"
echo "  • Checkpoints"
echo "  • Erros e crashes"
echo ""
echo "Pressione Ctrl+C para parar"
echo ""
echo "=========================================="
echo ""

# Limpar logs antigos
adb logcat -c

echo "📱 Aguardando dispositivo Android..."
adb wait-for-device

echo "✅ Dispositivo conectado!"
echo ""
echo "Agora:"
echo "  1. Abra o app no celular"
echo "  2. Se o app fechar, os logs serão capturados abaixo"
echo "  3. Pressione Ctrl+C para parar a captura"
echo ""
echo "=========================================="
echo ""

# Capturar logs com filtros relevantes
adb logcat | grep -E "MAIN|CHECKPOINT|CRASH|ERROR|Flutter|AndroidRuntime|FATAL|BootReceiver|LocationService|START|PERM|BG|FLUSH" --line-buffered





