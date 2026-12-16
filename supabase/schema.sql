-- SkyNEO · Área da equipe
-- Rode este arquivo inteiro uma vez no SQL Editor do projeto Supabase da SkyNEO.
-- Este arquivo fica num repositório público: não tem e-mails reais nem preços.
-- Antes de rodar, troque ceo@exemplo.com pelo e-mail de quem será admin. Os pacotes entram com valor 0:
-- o admin define os valores reais pelo site (Propostas > Pacotes > "Salvar como padrão do circuito").
-- Cria: equipe (quem pode entrar), circuitos (pacotes e números), textos (textos prontos por segmento)
-- e propostas (histórico). Tudo protegido por RLS: só quem está na tabela equipe lê; só admin altera.

-- ---------- tabelas ----------
create table if not exists public.equipe (
  user_id uuid primary key references auth.users (id) on delete cascade,
  nome text not null,
  email text,
  papel text not null default 'vendedor' check (papel in ('admin', 'vendedor')),
  whatsapp text,
  criado_em timestamptz not null default now()
);

create table if not exists public.circuitos (
  id text primary key check (id in ('h', 'r', 'c')),
  nome text not null,
  dados jsonb not null,
  atualizado_em timestamptz not null default now(),
  atualizado_por uuid references auth.users (id) on delete set null
);

create table if not exists public.textos (
  id bigint generated always as identity primary key,
  segmento text not null,
  ordem int not null default 0,
  argumento text,
  ideias text,
  faixas text,
  frase text,
  impacto text,
  chamada text
);

create table if not exists public.propostas (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  vendedor_id uuid default auth.uid() references auth.users (id) on delete set null,
  vendedor_nome text,
  marca text not null,
  circuito text not null check (circuito in ('h', 'r', 'c')),
  resumo jsonb,
  dados jsonb not null
);
create index if not exists propostas_criado_em on public.propostas (criado_em desc);
create index if not exists propostas_vendedor on public.propostas (vendedor_id);

-- ---------- quem é da equipe ----------
create or replace function public.sou_membro() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.equipe where user_id = (select auth.uid()));
$$;

create or replace function public.sou_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.equipe where user_id = (select auth.uid()) and papel = 'admin');
$$;

-- Todo usuário criado no painel (Authentication > Users > Add user) entra na equipe como vendedor.
-- A Eliane entra como admin.
create or replace function public.novo_membro() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.equipe (user_id, nome, email, papel)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'nome', ''), split_part(new.email, '@', 1)),
    new.email,
    case when lower(new.email) = 'ceo@exemplo.com' then 'admin' else 'vendedor' end
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists ao_criar_usuario on auth.users;
create trigger ao_criar_usuario after insert on auth.users
  for each row execute function public.novo_membro();

-- Usuários que já existiam antes deste arquivo
insert into public.equipe (user_id, nome, email, papel)
select id, split_part(email, '@', 1), email,
       case when lower(email) = 'ceo@exemplo.com' then 'admin' else 'vendedor' end
from auth.users
on conflict (user_id) do nothing;

-- ---------- acesso ----------
alter table public.equipe enable row level security;
alter table public.circuitos enable row level security;
alter table public.textos enable row level security;
alter table public.propostas enable row level security;

revoke all on public.equipe, public.circuitos, public.textos, public.propostas from anon;
grant select, insert, update, delete on public.equipe, public.circuitos, public.textos, public.propostas to authenticated;
grant execute on function public.sou_membro(), public.sou_admin() to authenticated;

drop policy if exists "equipe: ver a si mesmo ou admin" on public.equipe;
create policy "equipe: ver a si mesmo ou admin" on public.equipe for select to authenticated
  using (user_id = (select auth.uid()) or (select public.sou_admin()));
drop policy if exists "equipe: admin altera" on public.equipe;
create policy "equipe: admin altera" on public.equipe for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

drop policy if exists "circuitos: equipe lê" on public.circuitos;
create policy "circuitos: equipe lê" on public.circuitos for select to authenticated
  using ((select public.sou_membro()));
drop policy if exists "circuitos: admin altera" on public.circuitos;
create policy "circuitos: admin altera" on public.circuitos for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

drop policy if exists "textos: equipe lê" on public.textos;
create policy "textos: equipe lê" on public.textos for select to authenticated
  using ((select public.sou_membro()));
drop policy if exists "textos: admin altera" on public.textos;
create policy "textos: admin altera" on public.textos for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

drop policy if exists "propostas: ver as suas ou admin" on public.propostas;
create policy "propostas: ver as suas ou admin" on public.propostas for select to authenticated
  using (vendedor_id = (select auth.uid()) or (select public.sou_admin()));
drop policy if exists "propostas: membro registra as suas" on public.propostas;
create policy "propostas: membro registra as suas" on public.propostas for insert to authenticated
  with check (vendedor_id = (select auth.uid()) and (select public.sou_membro()));
drop policy if exists "propostas: admin apaga" on public.propostas;
create policy "propostas: admin apaga" on public.propostas for delete to authenticated
  using ((select public.sou_admin()));

-- ---------- valores iniciais dos circuitos (o admin muda depois pelo site) ----------
insert into public.circuitos (id, nome, dados) values
('h', 'Hotéis · Circuito SkyNEO Hospitality', '{
  "tempMes": 0, "tempN": 4, "tempNome": "Dezembro a março", "vista": 0, "extMes": 0, "extN": 6,
  "anualMes": 0, "anualN": 12,
  "hoteis": "Hotel Sibara\nIlha da Madeira\nHotel dos Açores\nPlaza Camboriú\nHamburgo Palace\nMarambaia\nHilton Garden Inn\nD’Sintra\nSan Marino\nSanta Inn\nMercure",
  "telas": 11, "telasDesc": "LED verticais de 1,90 m de altura", "exh": 15, "horas": 20, "dias": 30, "seg": 15, "maxAnun": 10,
  "estadia": 5, "alcA": 28100, "alcM": 21070, "alcB": 13890, "pass": 5
}'),
('r', 'Restaurantes · Circuito de Restaurantes', '{
  "tempMes": 0, "tempN": 4, "tempNome": "Dezembro a março", "vista": 0, "extMes": "", "extN": 6,
  "anualMes": 0, "anualN": 12,
  "hoteis": "Passeio San Miguel | 1 totem LED de alto impacto na área de circulação, para quem chega no Passeio\nPizzaria Bis (Passeio San Miguel) | 6 telas indoor, com alta retenção visual durante o consumo\nRestaurante Le Bistrot (antigo Paris) | 3 telas: uma em cada banheiro e uma no salão",
  "telas": 10, "telasDesc": "digitais: 9 indoor e 1 totem LED", "exh": 15, "horas": 12, "dias": 30, "seg": 15, "maxAnun": 10,
  "estadia": "", "alcA": "", "alcM": "", "alcB": "", "pass": ""
}'),
('c', 'Hotéis + Restaurantes', '{
  "tempMes": 0, "tempN": 4, "tempNome": "Dezembro a março", "vista": 0, "extMes": "", "extN": 6,
  "anualMes": 0, "anualN": 12
}')
on conflict (id) do nothing;

-- ---------- textos prontos por segmento ({marca} vira o nome da marca) ----------
insert into public.textos (segmento, ordem, argumento, ideias, faixas, frase, impacto, chamada)
select * from (values
('Restaurante e bar', 1,
 'Turistas e moradores escolhem onde comer olhando ao redor. {marca} aparece no momento em que o público decide a próxima refeição, a poucos minutos dos pontos do circuito.',
 E'Prato do dia em destaque no fim da tarde\nCardápio e endereço pelo QR code\nNoites temáticas anunciadas na semana',
 E'Sua próxima\nmesa está\naqui perto', 'Cozinha da casa, ambiente acolhedor e serviço sem pressa', 'que fome…', 'Veja o cardápio'),
('Cafeteria e confeitaria', 2,
 'Quem está a passeio procura um bom café entre um programa e outro. {marca} entra na rotina do público logo cedo e no meio da tarde.',
 E'Café da manhã nas primeiras horas do dia\nDoces da casa em destaque à tarde\nEndereço e horário pelo QR code',
 E'Seu café\nfavorito\nfica aqui', 'Café especial e doces da casa para começar bem o dia', 'humm…', 'Passe para um café'),
('Passeios e turismo', 3,
 'Hóspedes e visitantes chegam querendo saber o que fazer na cidade. {marca} vira a resposta na hora em que o roteiro do dia está sendo montado.',
 E'Passeio do dia com horários de saída\nReserva direta pelo QR code\nRoteiros de chuva para dias nublados',
 E'O melhor de\nBalneário\ncomeça aqui', 'Passeios para todas as idades, com saídas todos os dias', 'uau…', 'Reserve seu passeio'),
('Imobiliária e construtora', 4,
 'Muitos visitantes de Balneário Camboriú pensam em ter um imóvel na cidade. {marca} fala com esse público enquanto ele vive a experiência de estar aqui.',
 E'Lançamento em destaque na alta temporada\nTour virtual do decorado pelo QR code\nPlantão de vendas aos fins de semana',
 E'Morar aqui\npode ser\no próximo passo', 'Conheça os empreendimentos e agende uma visita', 'imagine…', 'Agende uma visita'),
('Concessionária de veículos', 5,
 'O público do circuito tem renda e está em clima de novidade. {marca} apresenta os modelos para quem está com tempo para olhar com calma.',
 E'Modelo do mês em vídeo de 15 segundos\nAgendamento de test drive pelo QR code\nCampanha institucional fora da temporada',
 E'Seu próximo\ncarro está\na caminho', 'Conheça os modelos e agende um test drive', 'pronto?', 'Agende um test drive'),
('Loja e moda', 6,
 'Quem viaja reserva parte do orçamento para compras. {marca} entra na lista de paradas do dia antes que o visitante decida onde gastar.',
 E'Coleção de verão em destaque\nLocalização da loja pelo QR code\nPeças novas anunciadas toda semana',
 E'A peça que\nfaltava na\nsua viagem', 'Coleção nova e atendimento para quem está de passagem', 'amei…', 'Conheça a loja'),
('Clínica, estética e bem-estar', 7,
 'Férias também são hora de se cuidar. {marca} fala com um público que tem tempo livre e procura experiências de bem-estar na cidade.',
 E'Procedimentos rápidos para quem está de passagem\nAgenda e contato pelo QR code\nPacotes para casais e grupos',
 E'Um tempo\nsó para\nvocê', 'Cuidado e bem-estar com hora marcada, perto de você', 'relaxa…', 'Agende seu horário'),
('Vida noturna e eventos', 8,
 'À noite, turistas e moradores procuram o que fazer. {marca} aparece justamente na hora em que a programação está sendo decidida.',
 E'Agenda da semana com atrações\nIngressos e lista pelo QR code\nEventos especiais na alta temporada',
 E'A noite\ncomeça\naqui', 'Programação da semana com música ao vivo e boa companhia', 'bora?', 'Veja a agenda')
) as t(segmento, ordem, argumento, ideias, faixas, frase, impacto, chamada)
where not exists (select 1 from public.textos);
