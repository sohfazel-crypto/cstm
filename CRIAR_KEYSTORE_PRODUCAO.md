# 🔐 Criar Keystore para Produção

## ⚠️ Importante

O app está configurado para usar uma keystore de **debug** temporariamente. Para produção, você **DEVE** criar uma keystore própria.

## 📋 Criar Keystore de Produção

### 1. Gerar Keystore

```bash
cd android/app
keytool -genkey -v -keystore release.keystore -alias tracker-release -keyalg RSA -keysize 2048 -validity 10000
```

**Você será solicitado a informar:**
- Senha da keystore (guarde com segurança!)
- Senha da chave (pode ser a mesma)
- Nome completo, organização, cidade, estado, código do país

### 2. Criar arquivo key.properties

Crie o arquivo `android/key.properties`:

```properties
storePassword=SUA_SENHA_AQUI
keyPassword=SUA_SENHA_AQUI
keyAlias=tracker-release
storeFile=app/release.keystore
```

**⚠️ IMPORTANTE:**
- **NUNCA** commite o arquivo `key.properties` no Git
- **NUNCA** commite a keystore no Git
- Adicione ao `.gitignore`:
  ```
  android/key.properties
  android/app/release.keystore
  android/app/*.keystore
  ```

### 3. Adicionar ao .gitignore

```bash
echo "android/key.properties" >> .gitignore
echo "android/app/release.keystore" >> .gitignore
echo "android/app/*.keystore" >> .gitignore
```

## 🔄 Build de Release

Após configurar a keystore de produção:

```bash
flutter build apk --release
```

O APK será assinado com sua keystore de produção.

## 📱 Assinatura Atual (Debug)

Atualmente, o app usa uma keystore de debug (`debug.keystore`) que:
- ✅ Permite compilar e testar
- ❌ **NÃO deve ser usada para produção**
- ❌ APKs assinados com debug não podem ser publicados na Play Store

## 🔒 Backup da Keystore

**CRÍTICO:** Faça backup da keystore de produção em local seguro!

Se você perder a keystore:
- ❌ Não poderá atualizar o app na Play Store
- ❌ Terá que criar um novo app com novo package name
- ❌ Perderá todos os usuários existentes

---

**Status atual:** Usando keystore de debug (apenas para testes)
