# SkyNEO

Site da SkyNEO — Circuito Hospitality: mídia digital OOH em telas LED verticais nas recepções de hotéis de Balneário Camboriú e região.

Página estática única (`index.html`), publicada pelo GitHub Pages.

## Área da equipe (`/equipe/`)

Login da equipe de vendas com o CRM de negócios em quadro, o financeiro (com as comissões de cada vendedor), os geradores de proposta (A4, circuitos de hotéis, restaurantes e os dois juntos) e de vídeo para os totens (MP4 256 × 768), textos prontos por segmento e histórico das propostas. Tudo sem custo: GitHub Pages + Supabase no plano gratuito.

- `equipe/index.html`: a página (login, abas Painel, Negócios, Histórico, Propostas, Vídeos e Equipe).
- `equipe/config.js`: endereço e chave pública do projeto Supabase.
- `supabase/schema.sql`: tabelas, regras de acesso e valores iniciais.

### Configurar (uma vez)

Projeto Supabase "Skyneo" (organização SkyNeo, dona Eliane Cellarius), já configurado em 15/12/2026.

1. **SQL Editor**: rodar, nesta ordem, `supabase/schema.sql`, `supabase/02-acessos.sql` (e-mails liberados, papel de gerente) `supabase/03-painel.sql` (situação das propostas e ocupação dos circuitos) `supabase/04-crm.sql` (CRM: negócios, linha do tempo, etapas e plataforma de assinatura) e `supabase/05-financeiro.sql` (financeiro, comissões e comprovantes). O 04 e o 05 podem rodar de novo sem perder nada; o botão "Copiar o código" da área da equipe copia os dois juntos.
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

### CRM (aba Negócios)

Quadro no estilo do Pipedrive. Começa com cinco etapas (Lead, Contato feito, Proposta enviada, Negociação e Contrato para assinar), que o admin muda em **"Etapas do funil"**. Ganho e perdido saem do quadro e ficam nas listas "Ganhos" e "Perdidos".

- **Etapas do funil** (admin): trocar o nome, mudar a ordem, mudar a chance de fechar, adicionar (até 12) e remover. Ao remover uma etapa com negócios, escolhe-se para qual etapa eles vão. Cada etapa pode ter uma função: "Recebe as propostas" (onde caem os negócios criados por um PDF), "Negociação" (muda a situação da proposta para Em negociação) e "Contrato para assinar" (onde vai o negócio quando o link do contrato é colado). Vale para toda a equipe na hora.

- **Arrastar**: o cartão muda de etapa ao ser solto em outra coluna. Ao arrastar, aparecem embaixo as faixas Ganho e Perdido. No celular, segure o cartão meio segundo antes de arrastar. Pelo teclado, Enter abre o negócio e a barra de etapas fica no topo dele.
- **Cartão**: marca, contato, circuito, valor, dono, próximo passo (em vermelho quando venceu) e a situação da assinatura. A partir de 15 dias na mesma etapa, o cartão avisa. O número vermelho no menu são os seus próximos passos vencidos.
- **Negócio aberto**: dados da marca, próximo passo com datas rápidas, contato com botão de WhatsApp, proposta, contrato e uma linha do tempo com as notas e cada mudança (o banco registra sozinho etapa, proposta, contrato e troca de dono).
- **Ligado ao gerador**: "Gerar proposta" abre Propostas com a marca, o segmento (e o texto pronto dele) e o circuito do negócio. Cada PDF baixado liga a proposta ao negócio da marca; se a marca ainda não tem negócio, ele é criado em "Proposta enviada", com o próximo passo "Confirmar se a proposta chegou" em dois dias.
- **Ligado ao Histórico e ao Painel**: negociação, ganho e perda mudam a situação da proposta ligada, e o contrário também. Ao marcar ganho, escolhe-se o plano e a marca passa a ocupar uma cota no circuito (mesmo sem proposta).
- **Assinatura de contratos**: o botão do negócio abre a plataforma escolhida pelo admin na aba Equipe (Autentique, ZapSign, Clicksign, DocuSign, Assinador gov.br ou outra). "Copiar dados do contrato" junta marca, contato, circuito, plano e valor. Colar o link do documento marca o contrato como enviado e leva o negócio para "Contrato para assinar"; "Assinado" leva para ganho. "Mandar o link pelo WhatsApp" abre a conversa com a mensagem pronta.
- **Previsão ponderada**: valor em aberto vezes a chance de cada etapa (de partida: Lead 10%, Contato 20%, Proposta 40%, Negociação 60%, Contrato 90%).
- **Planilha**: "Exportar planilha" baixa os negócios filtrados em CSV.
- Na ativação, as propostas que já estão no Histórico viram negócios (a mais recente de cada marca e vendedor).

### Financeiro (admin) e Comissões (vendedor)

Feito para quem não é da área: o sistema calcula, o contador confere.

- **Parcelas sozinhas**: ao marcar um negócio como ganho, escolhe-se o 1º vencimento e o número de parcelas (de partida: 4 na Alta Temporada, 6 na Temporada, 12 no Anual). Cada parcela gera também a comissão do vendedor e o repasse aos hotéis e restaurantes, nas porcentagens dos ajustes. Mudar o valor ou o plano refaz só as parcelas ainda não pagas; perder o negócio apaga as não pagas.
- **Mês na tela**: Entrou, Saiu, Imposto a separar (a % que o contador passar, sobre o que entrou) e Sobrou. Parcelas atrasadas no topo, com "Cobrar no WhatsApp" (mensagem pronta). Comissão e repasse só vencem depois que o cliente paga.
- **Lançamentos**: contas a pagar e a receber, com repetição de 3, 6 ou 12 meses, "Marcar pago/recebido" e comprovante (foto ou PDF, guardado no Supabase, só admin vê).
- **Nota fiscal**: "Emitir nota" mostra os dados prontos para copiar e o link do Emissor Nacional (em Balneário Camboriú a NFS-e sai por lá desde 01/01/2026), ou manda os dados ao contador pelo WhatsApp. Depois, anota-se o número.
- **Pacote do contador**: um .zip do mês com resumo em PDF, planilhas de entradas, saídas e notas e os comprovantes, com botão para mandar por e-mail ou WhatsApp.
- **Ajustes do financeiro**: regime, quem emite a nota, % do imposto, dia da guia, % de comissão e de repasse, código do serviço e contatos do contador. Quem responde é a Eliane com o contador.
- **Vendedor**: a mesma aba vira "Comissões" e mostra só as comissões dele, com a situação de cada uma. Gerente não vê o financeiro.
- **Melhoria guardada (opção B)**: emissão automática da nota por uma API, com custo mensal e certificado digital A1. Fica escrita no fim da página do Financeiro e na janela da nota, para não ser esquecida.

### O que cada papel pode

- **Vendedor**: usa os geradores, vê os pacotes e os textos prontos e vê só as próprias propostas, os próprios negócios e as próprias comissões.
- **Gerente**: tudo isso e vê o histórico, o painel e os negócios da equipe inteira (e escreve notas neles).
- **Admin**: tudo isso, vê e muda o financeiro, muda as etapas do funil, muda os pacotes de cada circuito ("Salvar como padrão do circuito"), libera ou tira acessos, escolhe a plataforma de assinatura e muda ou passa adiante os negócios de qualquer pessoa. Textos prontos novos: **Table Editor > textos** no Supabase (`{marca}` vira o nome da marca).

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
