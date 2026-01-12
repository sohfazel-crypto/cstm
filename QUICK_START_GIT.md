# 🚀 Quick Start - Git

## ✅ Repositório Inicializado!

O repositório Git foi criado. Agora você pode:

---

## 📋 Comandos Básicos

### 1. Ver o que mudou
```bash
git status
```

### 2. Adicionar arquivos
```bash
# Adicionar tudo
git add .

# OU adicionar arquivos específicos
git add lib/
git add pubspec.yaml
```

### 3. Fazer commit
```bash
git commit -m "Versão inicial do Tracker Consultomaq"
```

### 4. Conectar com GitHub (opcional)

```bash
# Criar repositório no GitHub primeiro, depois:
git remote add origin https://github.com/SEU-USUARIO/tracker-consultomaq.git
git push -u origin main
```

---

## 🎯 Para iOS (GitHub Actions)

Se você quer usar GitHub Actions para compilar iOS:

1. **Adicionar tudo:**
   ```bash
   git add .
   git commit -m "Adicionar suporte iOS"
   ```

2. **Criar repositório no GitHub:**
   - Acesse: https://github.com/new
   - Nome: `tracker-consultomaq`
   - Crie o repositório

3. **Conectar e fazer push:**
   ```bash
   git remote add origin https://github.com/SEU-USUARIO/tracker-consultomaq.git
   git push -u origin main
   ```

4. **GitHub Actions executará automaticamente!**
   - Vá em **Actions** no GitHub
   - Baixe o IPA em **Artifacts**

---

## 📝 Arquivos Ignorados

O `.gitignore` já está configurado para ignorar:
- ✅ Builds (APK, IPA)
- ✅ Keystores
- ✅ Arquivos temporários
- ✅ Zone.Identifier

**Arquivos importantes são commitados:**
- ✅ Código fonte
- ✅ Configurações
- ✅ Documentação
- ✅ Scripts

---

## ⚡ Comandos Rápidos

```bash
# Status
git status

# Adicionar tudo e commitar
git add .
git commit -m "Sua mensagem"

# Ver histórico
git log --oneline -10

# Ver diferenças
git diff
```

---

**Pronto!** Agora você pode usar Git normalmente. 🎉
