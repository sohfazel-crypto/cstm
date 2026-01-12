#!/bin/bash

echo "🔧 Corrigindo permissões do Android SDK..."

# Solução 1: Dar permissões ao diretório
echo "📝 Aplicando permissões ao diretório /usr/lib/android-sdk..."
sudo chown -R $USER:$USER /usr/lib/android-sdk
sudo chmod -R 755 /usr/lib/android-sdk

if [ $? -eq 0 ]; then
    echo "✅ Permissões aplicadas!"
    echo ""
    echo "📋 Verificando:"
    ls -ld /usr/lib/android-sdk
    echo ""
    echo "📦 Agora você pode compilar:"
    echo "   flutter build apk --debug"
else
    echo "❌ Erro ao aplicar permissões"
    echo ""
    echo "💡 Alternativa: Use SDK em ~/android-sdk"
    echo "   Veja FIX_SDK_PERMISSIONS.md para mais opções"
    exit 1
fi
