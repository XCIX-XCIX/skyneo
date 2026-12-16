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

### Design v2 (no ar desde 16/12/2026)

O site inteiro usa o mesmo design: home (`/`), área da equipe (`/equipe/`) e página não encontrada (`404.html`).

- Home: identidade azul céu, totem rodando a grade, números com a conta explicada (15 por hora × 11 telas × 20 horas × 30 dias), hotéis, restaurantes, cotas, dúvidas e contato. Instagram oficial: [@skyneomidia](https://www.instagram.com/skyneomidia/) (no contato, no rodapé e nos dados estruturados). Sem link de e-mail enquanto não houver o endereço real. Na lista de hotéis, passar o mouse (ou tocar, no celular) sobre um nome abre um cartão com quartos, hóspedes por mês na alta (estimativa SkyNEO proporcional aos quartos, somando os 28.100 da proposta), exibições da cota naquela tela, localização e destaques; os dados ficam em `HOTEL_DADOS` no gerador da home. O acesso da equipe aparece como botão "Equipe" na barra do topo (telas a partir de 520 px de largura), como "Área da equipe" no fim do menu em celulares, e como botão no rodapé.
- Área da equipe: menu lateral (barra de abas no celular), tela de entrada com o totem, Painel como página inicial com a lista "Em aberto", Histórico com filtros e planilha (CSV), Equipe com "Copiar convite", tema claro/escuro. `/equipe/?demo` abre com dados fictícios, sem login e sem tocar no banco.
- Fontes: `assets/fonts/` (servidas pelo próprio site). Imagem da prévia do link (WhatsApp, redes): `og.png`.
- Os endereços usados na revisão (`/v2/` e `/equipe/v2/`) redirecionam para as páginas principais.
- Para voltar ao site anterior: o ramo `v1-no-ar` guarda o estado de antes da troca.

### Ícone do site

`favicon.ico`, `favicon.svg`, `apple-touch-icon.png`, `icon-192.png`, `icon-512.png` e `icon-maskable-512.png` na raiz: o "O" do logo (a tela do totem) em tinta sobre o azul céu. Os manifestos (`site.webmanifest` e `equipe/manifest.webmanifest`) permitem adicionar o site e a área da equipe à tela inicial do celular.

### Plano gratuito

O Supabase pausa projetos gratuitos depois de um tempo sem nenhum acesso. Se acontecer, reativar no painel (Restore project): nada se perde.
