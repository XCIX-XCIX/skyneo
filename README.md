# SkyNEO

Site da SkyNEO — Circuito Hospitality: mídia digital OOH em telas LED verticais nas recepções de hotéis de Balneário Camboriú e região.

Página estática única (`index.html`), publicada pelo GitHub Pages.

## Área da equipe (`/equipe/`)

Login da equipe de vendas com os geradores de proposta (A4, circuitos de hotéis, restaurantes e os dois juntos) e de vídeo para os totens (MP4 256 × 768), textos prontos por segmento e histórico das propostas. Tudo sem custo: GitHub Pages + Supabase no plano gratuito.

- `equipe/index.html`: a página (login, abas Propostas, Vídeos e Histórico).
- `equipe/config.js`: endereço e chave pública do projeto Supabase.
- `supabase/schema.sql`: tabelas, regras de acesso e valores iniciais.

### Configurar (uma vez)

Projeto Supabase "Skyneo" (organização SkyNeo, dona Eliane Cellarius), já configurado em 15/12/2026.

1. **SQL Editor**: rodar `supabase/schema.sql` e depois `supabase/02-acessos.sql` (lista de e-mails liberados, papel de gerente).
2. **Authentication > Sign In / Providers > Email**: cadastro ligado ("Allow new users to sign up") e **"Confirm email" desligado**. É seguro: o banco recusa qualquer conta cujo e-mail não esteja na lista de acessos.
3. **Authentication > URL Configuration**: Site URL = `https://skyneomidia.com.br/equipe/`.
4. `equipe/config.js`: Project URL e chave "anon public" (já preenchidos).

### Pôr alguém na equipe

Pelo próprio site, logada como admin: aba **Histórico > Acessos da equipe**, preencher nome, e-mail e papel e clicar em "Liberar acesso". A pessoa abre `skyneomidia.com.br/equipe/`, toca em **"Primeiro acesso? Crie sua senha"** e escolhe a senha dela. Ninguém mais vê essa senha.

- Esqueceu a senha: "Liberar nova senha" na lista; a pessoa refaz o primeiro acesso.
- Tirar alguém da equipe: "Tirar acesso" na lista (o acesso cai na hora).
- Mudar papel ou nome: liberar de novo o mesmo e-mail com o papel ou nome novo.

### O que cada papel pode

- **Vendedor**: usa os geradores, vê os pacotes e os textos prontos e vê só as próprias propostas no histórico.
- **Gerente**: tudo isso e vê o histórico da equipe inteira.
- **Admin**: tudo isso, muda os pacotes de cada circuito ("Salvar como padrão do circuito") e libera ou tira acessos. Textos prontos novos: **Table Editor > textos** no Supabase (`{marca}` vira o nome da marca).

### Plano gratuito

O Supabase pausa projetos gratuitos depois de um tempo sem nenhum acesso. Se acontecer, reativar no painel (Restore project): nada se perde.
