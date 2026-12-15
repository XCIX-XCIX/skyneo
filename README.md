# SkyNEO

Site da SkyNEO — Circuito Hospitality: mídia digital OOH em telas LED verticais nas recepções de hotéis de Balneário Camboriú e região.

Página estática única (`index.html`), publicada pelo GitHub Pages.

## Área da equipe (`/equipe/`)

Login da equipe de vendas com os geradores de proposta (A4, circuitos de hotéis, restaurantes e os dois juntos) e de vídeo para os totens (MP4 256 × 768), textos prontos por segmento e histórico das propostas. Tudo sem custo: GitHub Pages + Supabase no plano gratuito.

- `equipe/index.html`: a página (login, abas Propostas, Vídeos e Histórico).
- `equipe/config.js`: endereço e chave pública do projeto Supabase.
- `supabase/schema.sql`: tabelas, regras de acesso e valores iniciais.

### Configurar (uma vez)

1. **Eliane** cria a conta em supabase.com com cellariuseliane@gmail.com, cria a organização "SkyNEO" (plano Free) e o projeto "skyneo" na região South America (São Paulo).
2. No projeto, **SQL Editor > New query**: colar todo o `supabase/schema.sql` e clicar em Run.
3. **Authentication > Sign In / Providers**: desligar "Allow new users to sign up" (ninguém se cadastra sozinho). Deixar o login por e-mail ligado.
4. **Authentication > URL Configuration**: Site URL = `https://skyneomidia.com.br`.
5. **Project Settings > API**: copiar a "Project URL" e a chave "anon public" para o `equipe/config.js`.

### Pôr alguém na equipe

**Authentication > Users > Add user > Create new user**: e-mail, senha inicial e "Auto Confirm User" marcado. A pessoa entra como vendedora automaticamente (a Eliane entra como admin). Nenhum e-mail é enviado.

- Mudar o nome que aparece ou dar papel de admin: **Table Editor > equipe** (coluna `nome` e `papel` = `admin` ou `vendedor`).
- Esqueceu a senha: em Users, abrir a pessoa e definir uma nova.
- Tirar alguém da equipe: em Users, apagar o usuário.

### O que cada papel pode

- **Vendedor**: usa os geradores, vê os pacotes e os textos prontos e vê só as próprias propostas no histórico.
- **Admin**: tudo isso, vê o histórico da equipe inteira e muda os pacotes de cada circuito pelo botão "Salvar como padrão do circuito". Textos prontos novos: **Table Editor > textos** (`{marca}` vira o nome da marca).

### Plano gratuito

O Supabase pausa projetos gratuitos depois de um tempo sem nenhum acesso. Se acontecer, reativar no painel (Restore project): nada se perde.
