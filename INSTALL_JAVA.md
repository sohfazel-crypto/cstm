# Instalação do Java (JDK) para Compilar APK

## Instalação Rápida

Execute no terminal:

```bash
sudo apt update
sudo apt install -y openjdk-17-jdk
```

## Configurar JAVA_HOME

Após instalar, configure as variáveis de ambiente:

```bash
echo 'export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64' >> ~/.bashrc
echo 'export PATH="$JAVA_HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

## Verificar Instalação

```bash
java -version
javac -version
echo $JAVA_HOME
```

Deve mostrar algo como:
```
openjdk version "17.0.x"
```

## Compilar APK

Após instalar o Java:

```bash
flutter build apk --debug
```

O APK será gerado em: `build/app/outputs/flutter-apk/app-debug.apk`

## Alternativa: Usar Java do Windows (se já instalado)

Se você tem Java instalado no Windows, pode configurar no WSL:

```bash
# Encontre o caminho do Java no Windows (geralmente):
# C:\Program Files\Java\jdk-17

# Configure no WSL:
export JAVA_HOME=/mnt/c/Program\ Files/Java/jdk-17
export PATH="$JAVA_HOME/bin:$PATH"
```

## Versões Recomendadas

- **JDK 17** (recomendado para Flutter/Android)
- **JDK 11** (também funciona)
- **JDK 8** (versão mínima, não recomendado)









