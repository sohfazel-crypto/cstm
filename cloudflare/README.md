# 📦 Deploy no Cloudflare Pages

## 🚀 Como fazer o deploy

### Opção 1: Via Cloudflare Dashboard (Recomendado)

1. **Acesse Cloudflare Dashboard**
   - Vá para [dash.cloudflare.com](https://dash.cloudflare.com)
   - Selecione sua conta

2. **Criar novo projeto no Pages**
   - Vá em **Pages** → **Create a project**
   - Conecte seu repositório Git (GitHub/GitLab) OU faça upload direto

3. **Upload direto (mais simples)**
   - Clique em **Upload assets**
   - Arraste a pasta `cloudflare/` completa
   - Adicione também o arquivo `app-release.apk` na raiz

4. **Configurar build**
   - **Project name**: `tracker-consultomaq` (ou o nome que preferir)
   - **Build command**: (deixe vazio - não precisa build)
   - **Build output directory**: `/` (raiz)

5. **Deploy**
   - Clique em **Save and Deploy**
   - Aguarde alguns minutos
   - Seu site estará disponível em `https://tracker-consultomaq.pages.dev`

---

### Opção 2: Via Wrangler CLI

```bash
# Instalar Wrangler
npm install -g wrangler

# Fazer login
wrangler login

# Deploy
cd cloudflare
wrangler pages deploy . --project-name=tracker-consultomaq
```

---

### Opção 3: Via Git (Automático)

1. **Criar repositório Git** (se ainda não tiver)
2. **Adicionar arquivos:**
   ```bash
   git add cloudflare/
   git commit -m "Adicionar página de download"
   git push
   ```

3. **Conectar no Cloudflare Pages:**
   - Vá em Pages → Create a project
   - Conecte seu repositório
   - Configure:
     - **Build command**: (vazio)
     - **Build output directory**: `cloudflare/`
   - Salve e faça deploy

---

## 📁 Estrutura de arquivos

```
cloudflare/
├── index.html          # Página de download
├── _redirects          # Configuração de redirects
├── app-release.apk     # APK do app (copiar de build/app/outputs/flutter-apk/)
└── README.md           # Este arquivo
```

---

## 📋 Passos após deploy

1. **Copiar APK para a pasta cloudflare:**
   ```bash
   cp build/app/outputs/flutter-apk/app-release.apk cloudflare/
   ```

2. **Fazer upload novamente** (ou commit se usar Git)

3. **Configurar domínio personalizado** (opcional):
   - No Cloudflare Pages, vá em **Custom domains**
   - Adicione seu domínio (ex: `tracker.consultomaq.net`)

---

## 🔧 Configurações adicionais

### Adicionar MIME type para APK

No Cloudflare, adicione uma regra de Transform Rules ou Page Rules:

**Page Rule:**
- URL: `*app-release.apk`
- Setting: **Cache Level** → **Bypass**
- Setting: **Custom Cache Key** → Adicione header `Content-Type: application/vnd.android.package-archive`

Ou via Workers (mais avançado):

```javascript
addEventListener('fetch', event => {
  event.respondWith(handleRequest(event.request))
})

async function handleRequest(request) {
  const url = new URL(request.url)
  
  if (url.pathname.endsWith('.apk')) {
    const response = await fetch(request)
    const newResponse = new Response(response.body, response)
    newResponse.headers.set('Content-Type', 'application/vnd.android.package-archive')
    newResponse.headers.set('Content-Disposition', 'attachment; filename="app-release.apk"')
    return newResponse
  }
  
  return fetch(request)
}
```

---

## 📱 Testar

Após o deploy, acesse:
- `https://seu-projeto.pages.dev`
- Ou seu domínio personalizado

O link de download deve funcionar e o APK deve baixar corretamente.

---

## 🔄 Atualizar APK

Quando compilar uma nova versão:

1. Compile o APK:
   ```bash
   flutter build apk --release
   ```

2. Copie para a pasta cloudflare:
   ```bash
   cp build/app/outputs/flutter-apk/app-release.apk cloudflare/
   ```

3. Atualize a versão no `index.html`:
   ```html
   <div class="version">
       Versão 1.0.XX (Build XX)
   </div>
   ```

4. Faça novo deploy no Cloudflare Pages

---

## 💡 Dicas

- Use **Cloudflare R2** se quiser hospedar apenas o APK (mais barato para arquivos grandes)
- Configure **Cache** para o APK (mas pode causar problemas com atualizações)
- Use **Workers** para adicionar autenticação ou controle de acesso
- Configure **Analytics** no Cloudflare para ver estatísticas de downloads

---

## 🆘 Problemas comuns

### APK não baixa
- Verifique se o arquivo está na pasta correta
- Verifique permissões do arquivo
- Configure MIME type corretamente

### Página não carrega
- Verifique se todos os arquivos foram enviados
- Verifique logs no Cloudflare Dashboard
- Tente limpar cache do navegador

### Download muito lento
- Configure cache no Cloudflare
- Use Cloudflare R2 para arquivos grandes
- Configure CDN adequadamente
