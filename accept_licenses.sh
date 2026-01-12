#!/bin/bash

echo "📜 Aceitando licenças do Android SDK..."

sudo mkdir -p /usr/lib/android-sdk/licenses

# Licença do Android SDK
echo "24333f8a63b6825ea9c5514f83c2829b004d1fee" | sudo tee /usr/lib/android-sdk/licenses/android-sdk-license > /dev/null

# Licença do NDK (múltiplas versões)
echo "d975f751698a77b662f1254ddbeed3901e976f5a" | sudo tee /usr/lib/android-sdk/licenses/android-sdk-preview-license > /dev/null
echo "8403addf88ab4874007e1c1e80a0025de956b17f" | sudo tee /usr/lib/android-sdk/licenses/android-ndk-license > /dev/null

# Licença específica do NDK 28.2.13676358
echo "d56f5187479452e8b74f508bb97be4727e2f74d4" | sudo tee /usr/lib/android-sdk/licenses/android-ndk-r21-license > /dev/null

# Outras licenças comuns
echo "601085b94cd77f0b54ff86406957099ebe79c4d6" | sudo tee /usr/lib/android-sdk/licenses/android-googletv-license > /dev/null
echo "84831b9409646a918e30573bab4c9c91346d8abd" | sudo tee /usr/lib/android-sdk/licenses/android-sdk-arm-dbt-license > /dev/null

# Licença Intel x86
echo "d975f751698a77b662f1254ddbeed3901e976f5a" | sudo tee /usr/lib/android-sdk/licenses/intel-android-extra-license > /dev/null

echo "✅ Licenças aceitas!"
echo "📋 Verificando:"
ls -la /usr/lib/android-sdk/licenses/
