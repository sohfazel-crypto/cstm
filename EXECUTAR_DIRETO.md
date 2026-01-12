# Executar App Diretamente no Celular (Sem Gerar APK)

## Passos

### 1. Conectar o Celular via USB

1. Conecte o cabo USB no celular e no computador
2. No celular, quando aparecer a notificação "Carregar via USB", toque nela
3. Selecione "Transferência de arquivos" ou "MTP"
4. **IMPORTANTE**: Ative "Depuração USB" nas opções do desenvolvedor

### 2. Verificar Conexão

```bash
adb devices
```

Deve aparecer algo como:
```
List of devices attached
ABC123XYZ    device
```

Se aparecer "unauthorized", no celular aparecerá um popup pedindo permissão - aceite!

### 3. Executar o App Diretamente

```bash
cd /home/willian/tracker_consultomaq
flutter run
```

O Flutter vai:
- Compilar o app
- Instalar no celular automaticamente
- Abrir o app
- Mostrar logs em tempo real

### 4. Hot Reload (Atualizar sem Reinstalar)

Enquanto o app está rodando:
- Pressione `r` no terminal para hot reload (atualiza mudanças rápidas)
- Pressione `R` para hot restart (reinicia o app)
- Pressione `q` para sair

## Vantagens

✅ Mais rápido que gerar APK
✅ Vê logs em tempo real
✅ Hot reload para testar mudanças rapidamente
✅ Não precisa instalar manualmente

## Troubleshooting

### Dispositivo não aparece:
```bash
# Reiniciar ADB
adb kill-server
adb start-server
adb devices
```

### Erro de permissão:
- No celular: Configurações > Opções do desenvolvedor > Depuração USB (ativar)
- Aceite o popup de autorização quando aparecer

### Erro "device offline":
```bash
adb kill-server
adb start-server
# Desconecte e reconecte o USB
adb devices
```






