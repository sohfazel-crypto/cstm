#!/bin/bash

echo "📱 Capturando logs do dispositivo Android..."
echo "Pressione Ctrl+C para parar"
echo ""

adb logcat -c  # Limpar logs anteriores
adb logcat | grep -E "(flutter|tracker|Rastreamento|SERVIÇO|ERRO|CRASH|FATAL|AndroidRuntime)" --color=always
