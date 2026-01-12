#!/bin/bash

# Script para remover arquivos :Zone.Identifier do projeto
# Esses arquivos são criados pelo Windows quando arquivos são baixados/copiados
# e causam erros no build do Android

echo "=========================================="
echo "🧹 Removendo arquivos :Zone.Identifier"
echo "=========================================="
echo ""

# Contar arquivos antes
BEFORE=$(find . -name "*:Zone.Identifier" -type f | wc -l)
echo "📊 Arquivos encontrados: $BEFORE"

if [ "$BEFORE" -eq 0 ]; then
    echo "✅ Nenhum arquivo :Zone.Identifier encontrado"
    exit 0
fi

# Remover arquivos
echo ""
echo "🗑️  Removendo arquivos..."
find . -name "*:Zone.Identifier" -type f -delete

# Contar arquivos depois
AFTER=$(find . -name "*:Zone.Identifier" -type f | wc -l)

if [ "$AFTER" -eq 0 ]; then
    echo "✅ Todos os arquivos :Zone.Identifier foram removidos ($BEFORE arquivos)"
else
    echo "⚠️  Ainda restam $AFTER arquivos :Zone.Identifier"
fi

echo ""
echo "✅ Limpeza concluída!"
echo ""
