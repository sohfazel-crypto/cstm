# 🔐 Solução: APK assinado com certificado diferente

## ❌ Problema

```
APK has been signed with a different certificate to previous APKs
```

Isso acontece quando o novo APK foi assinado com uma keystore diferente do APK anterior instalado no dispositivo.

## ✅ Soluções

### Opção 1: Desinstalar app antigo (Mais Simples)

**⚠️ ATENÇÃO:** Isso apagará todos os dados do app (configurações, preferências, etc.)

```bash
# Conectar dispositivo via USB e executar:
adb uninstall com.consultomaq.tracker

# Depois instalar o novo APK:
adb install build/app/outputs/flutter-apk/app-release.apk
```

**OU** desinstale manualmente:
1. Configurações → Apps → Tracker Consultomaq → Desinstalar
2. Instale o novo APK

---

### Opção 2: Usar keystore padrão do Android (Recomendado)

O Android cria uma keystore de debug padrão. Vamos usar ela:

```bash
# Verificar se existe
ls -la ~/.android/debug.keystore

# Se não existir, criar (Android cria automaticamente na primeira vez)
# Ou copiar a keystore atual para o local padrão
```

**Ajustar build.gradle para usar a keystore padrão:**

O build.gradle já está configurado para usar `debug.keystore` local. Podemos ajustar para usar a padrão do sistema.

---

### Opção 3: Usar a mesma keystore sempre

Se você tem a keystore original usada nos APKs anteriores:

1. Coloque a keystore em `android/app/` com nome `debug.keystore`
2. Ou configure `android/key.properties` apontando para ela

---

### Opção 4: Criar keystore de produção e usar sempre

Para evitar esse problema no futuro:

1. Crie uma keystore de produção (veja `CRIAR_KEYSTORE_PRODUCAO.md`)
2. Use sempre a mesma keystore para todos os builds
3. Configure `android/key.properties`

---

## 🔍 Verificar qual keystore está sendo usada

```bash
# Ver assinatura do APK atual
keytool -printcert -jarfile build/app/outputs/flutter-apk/app-release.apk

# Ver assinatura do APK instalado no dispositivo
adb shell dumpsys package com.consultomaq.tracker | grep -A 5 "signatures"
```

---

## 📋 Recomendação

**Para desenvolvimento/testes:**
- Use a Opção 1 (desinstalar e reinstalar)
- Ou ajuste para usar a keystore padrão do Android

**Para produção:**
- Crie uma keystore de produção
- Use sempre a mesma keystore
- Guarde a keystore em local seguro (backup!)

---

## 🛠️ Ajuste Rápido: Usar keystore padrão do Android

Se quiser usar a keystore padrão do Android (que geralmente é a mesma em todos os builds de debug):

1. O Android cria automaticamente em `~/.android/debug.keystore` na primeira vez
2. Podemos ajustar o build.gradle para usar essa keystore padrão
