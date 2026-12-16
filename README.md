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

1. **SQL Editor**: rodar, nesta ordem, `supabase/schema.sql`, `supabase/02-acessos.sql` (e-mails liberados, papel de gerente) e `supabase/03-painel.sql` (situação das propostas e ocupação dos circuitos).
2. **Authentication > Sign In / Providers > Email**: cadastro ligado ("Allow new users to sign up") e **"Confirm email" desligado**. É seguro: o banco recusa qualquer conta cujo e-mail não esteja na lista de acessos.
3. **Authentication > URL Configuration**: Site URL = `https://skyneomidia.com.br/equipe/`.
4. `equipe/config.js`: Project URL e chave "anon public" (já preenchidos).

### Pôr alguém na equipe

Pelo próprio site, logado como admin: aba **Equipe**, preencher nome, e-mail e papel e clicar em "Liberar acesso". A pessoa abre `skyneomidia.com.br/equipe/`, toca em **"Primeiro acesso? Crie sua senha"** e escolhe a senha dela. Ninguém mais vê essa senha.

- Esqueceu a senha: "Liberar nova senha" na lista; a pessoa refaz o primeiro acesso.
- Tirar alguém da equipe: "Tirar acesso" na lista (o acesso cai na hora).
- Mudar papel ou nome: liberar de novo o mesmo e-mail com o papel ou nome novo.

### Painel e situação das propostas

- Aba **Painel**: ocupação de cada circuito agora (as cotas de anunciante desenhadas como um totem, com as que vencem em até 30 dias), propostas geradas, valor em negociação, valor fechado, taxa de fechamento, propostas por semana ou mês, funil, ranking por vendedor e por segmento. Filtros de período e circuito no topo. Cada gráfico tem "Ver em tabela".
- Na aba **Histórico**, cada proposta tem uma situação: Enviada, Em negociação, Fechada ou Perdida. Ao marcar Fechada, escolhe-se o plano (Alta Temporada, Temporada ou Anual) e o valor sai do pacote da proposta. Uma cota fica ocupada pelo tempo do plano (4, 6 ou 12 meses) a partir da data em que foi fechada.
- O vendedor muda só a situação das próprias propostas; o admin muda todas.

### O que cada papel pode

- **Vendedor**: usa os geradores, vê os pacotes e os textos prontos e vê só as próprias propostas no histórico.
- **Gerente**: tudo isso e vê o histórico e o painel da equipe inteira.
- **Admin**: tudo isso, muda os pacotes de cada circuito ("Salvar como padrão do circuito") e libera ou tira acessos. Textos prontos novos: **Table Editor > textos** no Supabase (`{marca}` vira o nome da marca).

### v2 do design do site inteiro (em revisão)

A v2 é o mesmo design novo em todas as páginas, publicada ao lado da versão atual para aprovação.

| Página | Atual | v2 (em revisão) |
|---|---|---|
| Home | `/` | `/v2/` |
| Área da equipe | `/equipe/` | `/equipe/v2/` (com `?demo` abre com dados fictícios, sem login) |
| Página não encontrada | (padrão do GitHub) | `/404.html`, já valendo |

- Home v2: identidade azul céu, totem rodando a grade, números com a conta explicada (15 por hora × 11 telas × 20 horas × 30 dias), hotéis, restaurantes, cotas, dúvidas e contato. Mesmo conteúdo da home atual. Sem link de e-mail e Instagram enquanto não houver os endereços reais. Tem `noindex` enquanto está em revisão.
- Área da equipe v2: menu lateral (barra de abas no celular), tela de entrada com o totem, Painel como página inicial com a lista "Em aberto", Histórico com filtros e planilha (CSV), Equipe com "Copiar convite", tema claro/escuro. Usa o mesmo banco e o mesmo login. É uma cópia independente: até a troca, mudança de lógica feita em `equipe/index.html` precisa ser repetida em `equipe/v2/index.html`.
- Fontes de todas as páginas v2: `assets/fonts/` (servidas pelo próprio site). Imagem da prévia do link (WhatsApp, redes): `og.png`.

Para trocar o site pela v2:

1. Home: copiar `v2/index.html` para `index.html`, tirar a linha `<meta name="robots" content="noindex">` e trocar o link `/equipe/v2/` por `/equipe/`.
2. Área da equipe: copiar `equipe/v2/index.html` para `equipe/index.html`, trocar `../config.js` por `config.js` e o link `/v2/` por `/`.
3. Apagar as pastas `v2/` e `equipe/v2/`.

### Ícone do site

`favicon.ico`, `favicon.svg`, `apple-touch-icon.png`, `icon-192.png`, `icon-512.png` e `icon-maskable-512.png` na raiz: o "O" do logo (a tela do totem) em tinta sobre o azul céu. Os manifestos (`site.webmanifest` e `equipe/manifest.webmanifest`) permitem adicionar o site e a área da equipe à tela inicial do celular.

### Plano gratuito

O Supabase pausa projetos gratuitos depois de um tempo sem nenhum acesso. Se acontecer, reativar no painel (Restore project): nada se perde.
