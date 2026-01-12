# 📦 Inicializar Repositório Git

## ✅ Repositório Inicializado

O repositório Git foi inicializado. Agora você pode:

### 1. Configurar Git (se ainda não configurou)

```bash
git config --global user.name "Seu Nome"
git config --global user.email "seu@email.com"
```

### 2. Adicionar arquivos

```bash
# Ver o que será adicionado
git status

# Adicionar todos os arquivos
git add .

# OU adicionar arquivos específicos
git add lib/
git add pubspec.yaml
git add android/
git add cloudflare/
```

### 3. Fazer primeiro commit

```bash
git commit -m "Versão inicial do Tracker Consultomaq"
```

### 4. Conectar com repositório remoto (GitHub/GitLab)

```bash
# Criar repositório no GitHub primeiro, depois:
git remote add origin https://github.com/seu-usuario/tracker-consultomaq.git

# OU se já existe:
git remote set-url origin https://github.com/seu-usuario/tracker-consultomaq.git

# Fazer push
git branch -M main
git push -u origin main
```

---

## 📋 Arquivos Ignorados (.gitignore)

O arquivo `.gitignore` foi criado e ignora:
- ✅ Builds compilados (APK, IPA)
- ✅ Keystores e certificados
- ✅ Arquivos temporários
- ✅ Configurações locais
- ✅ Zone.Identifier (Windows)

**Arquivos importantes são mantidos:**
- ✅ Código fonte (lib/)
- ✅ Configurações (pubspec.yaml, android/, ios/)
- ✅ Documentação (.md)
- ✅ Scripts (.sh)

---

## 🚀 Próximos Passos

### Para iOS (GitHub Actions):

1. **Adicionar arquivos:**
   ```bash
   git add .
   git commit -m "Adicionar suporte iOS e GitHub Actions"
   ```

2. **Conectar GitHub:**
   ```bash
   git remote add origin https://github.com/seu-usuario/tracker-consultomaq.git
   git push -u origin main
   ```

3. **No GitHub:**
   - Vá em **Actions**
   - O workflow iOS executará automaticamente
   - Baixe o IPA em **Artifacts**

---

## 📝 Comandos Úteis

```bash
# Ver status
git status

# Ver diferenças
git diff

# Ver histórico
git log --oneline

# Adicionar arquivo específico
git add caminho/do/arquivo

# Commit com mensagem
git commit -m "Sua mensagem"

# Ver branches
git branch

# Criar nova branch
git checkout -b nova-feature

# Voltar para main
git checkout main
```

---

## ⚠️ Importante

**NUNCA commite:**
- ❌ Keystores (debug.keystore, release.keystore)
- ❌ key.properties
- ❌ APKs compilados
- ❌ Senhas ou tokens

**SEMPRE commite:**
- ✅ Código fonte
- ✅ Configurações do projeto
- ✅ Documentação
- ✅ Scripts úteis

---

**Status:** Repositório Git inicializado e pronto para uso!
