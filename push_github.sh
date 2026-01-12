#!/bin/bash

# Script para fazer push para GitHub
# Repositório: https://github.com/sohfazel-crypto/cstm.git

echo "=========================================="
echo "📤 Enviando para GitHub"
echo "=========================================="
echo ""

# Verificar se remote está configurado
if ! git remote get-url origin &> /dev/null; then
    echo "❌ Remote não configurado"
    echo "   Configurando..."
    git remote add origin https://github.com/sohfazel-crypto/cstm.git
fi

REMOTE_URL=$(git remote get-url origin)
echo "🔗 Repositório: $REMOTE_URL"
echo ""

# Verificar se há mudanças
if [ -z "$(git status --porcelain)" ]; then
    echo "⚠️  Nenhuma mudança para commitar"
    echo ""
    read -p "Deseja fazer push mesmo assim? (s/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        exit 0
    fi
else
    echo "📝 Arquivos para adicionar:"
    git status --short | head -10
    if [ $(git status --short | wc -l) -gt 10 ]; then
        echo "... e mais $(($(git status --short | wc -l) - 10)) arquivos"
    fi
    echo ""
    
    # Adicionar arquivos
    echo "➕ Adicionando arquivos..."
    git add .
    echo "✅ Arquivos adicionados"
    echo ""
    
    # Ler versão do pubspec.yaml
    VERSION=$(grep "^version:" pubspec.yaml | sed 's/version: //' 2>/dev/null || echo "1.0.19+19")
    
    # Commit
    echo "💾 Fazendo commit..."
    git commit -m "Versão inicial do Tracker Consultomaq v$VERSION

- App de rastreamento de localização em segundo plano
- Suporte Android completo
- Suporte iOS (via GitHub Actions)
- Otimizações de bateria implementadas
- Sistema de diagnóstico completo
- Fila offline para quando sem internet"
    
    if [ $? -eq 0 ]; then
        echo "✅ Commit realizado"
    else
        echo "❌ Erro ao fazer commit"
        exit 1
    fi
    echo ""
fi

# Verificar se já existe branch no remoto
echo "🔍 Verificando branch remota..."
git fetch origin 2>&1 | grep -q "main" && REMOTE_EXISTS=true || REMOTE_EXISTS=false

# Push
echo "📤 Enviando para GitHub..."
if [ "$REMOTE_EXISTS" = true ]; then
    echo "   (Branch main já existe no remoto)"
    git push -u origin main
else
    echo "   (Criando branch main no remoto)"
    git push -u origin main
fi

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "✅ Push realizado com sucesso!"
    echo "=========================================="
    echo ""
    echo "🌐 Repositório:"
    echo "   https://github.com/sohfazel-crypto/cstm"
    echo ""
    echo "🚀 GitHub Actions:"
    echo "   https://github.com/sohfazel-crypto/cstm/actions"
    echo ""
    echo "📱 O workflow iOS executará automaticamente!"
    echo "   Aguarde alguns minutos e baixe o IPA em Actions → Artifacts"
    echo ""
else
    echo ""
    echo "❌ Erro ao fazer push"
    echo ""
    echo "Possíveis soluções:"
    echo "1. Verificar credenciais Git"
    echo "2. Verificar permissões no repositório"
    echo "3. Tentar: git pull origin main --allow-unrelated-histories"
    exit 1
fi
