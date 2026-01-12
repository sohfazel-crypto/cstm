#!/bin/bash

echo "☕ Instalando Java JDK 17..."

sudo apt update
sudo apt install -y openjdk-17-jdk

if [ $? -eq 0 ]; then
    echo "✅ Java instalado!"
    
    # Configurar JAVA_HOME
    JAVA_PATH=$(readlink -f /usr/bin/java | sed "s:bin/java::")
    echo "export JAVA_HOME=$JAVA_PATH" >> ~/.bashrc
    echo 'export PATH="$JAVA_HOME/bin:$PATH"' >> ~/.bashrc
    
    export JAVA_HOME=$JAVA_PATH
    export PATH="$JAVA_HOME/bin:$PATH"
    
    echo ""
    echo "✅ Java configurado!"
    echo "📋 Versão instalada:"
    java -version
    echo ""
    echo "📋 JAVA_HOME: $JAVA_HOME"
    echo ""
    echo "⚠️ Execute: source ~/.bashrc (ou abra novo terminal)"
    echo "📦 Depois: flutter build apk --debug"
else
    echo "❌ Erro ao instalar Java"
    exit 1
fi
