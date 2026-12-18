-- SkyNEO · Área da equipe · parte 4 (rodar depois do 03-painel.sql)
-- CRM de negócios em quadro (no estilo do Pipedrive): os negócios e suas etapas, a linha do tempo de cada
-- negócio, os ajustes da equipe (as etapas do funil, que o admin muda pelo site, e a plataforma de assinatura),
-- o comprovante de exibição de cada negócio ganho e a renovação automática (30 dias antes do fim do plano).
-- Pode rodar de novo sem perder nada. Este arquivo é público: não tem e-mails, preços nem chaves.

-- ---------- tabelas ----------
create table if not exists public.negocios (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  etapa_em timestamptz not null default now(),
  dono_id uuid default auth.uid() references auth.users (id) on delete set null,
  dono_nome text,
  marca text not null check (length(btrim(marca)) between 1 and 120),
  contato text,
  telefone text,
  email text,
  documento text,
  segmento text,
  origem text,
  circuito text check (circuito in ('h', 'r', 'c')),
  etapa text not null default 'lead',
  valor numeric(12,2) check (valor is null or valor >= 0),
  plano text check (plano in ('alta', 'temporada', 'anual')),
  proposta_id bigint references public.propostas (id) on delete set null,
  contrato_url text check (contrato_url is null or contrato_url ~* '^https://'),
  contrato_status text check (contrato_status in ('enviado', 'assinado', 'recusado')),
  contrato_em timestamptz,
  proximo_passo text,
  proximo_em date,
  motivo_perda text,
  exibicao_url text,
  renovacao_de bigint references public.negocios (id) on delete set null
);
-- etapas livres: o admin cria, renomeia e remove etapas pelo site (ganho e perdido são fixas)
alter table public.negocios add column if not exists documento text;
alter table public.negocios add column if not exists exibicao_url text;
alter table public.negocios add column if not exists renovacao_de bigint references public.negocios (id) on delete set null;
alter table public.negocios drop constraint if exists negocios_exibicao_url_check;
alter table public.negocios add constraint negocios_exibicao_url_check check (exibicao_url is null or exibicao_url ~* '^https://');
create unique index if not exists negocios_renovacao on public.negocios (renovacao_de) where renovacao_de is not null;
alter table public.negocios drop constraint if exists negocios_etapa_check;
alter table public.negocios add constraint negocios_etapa_check check (etapa ~ '^[a-z0-9_]{1,40}$');
create index if not exists negocios_dono on public.negocios (dono_id);
create index if not exists negocios_etapa on public.negocios (etapa);
create index if not exists negocios_proposta on public.negocios (proposta_id);

create table if not exists public.atividades (
  id bigint generated always as identity primary key,
  negocio_id bigint not null references public.negocios (id) on delete cascade,
  criado_em timestamptz not null default now(),
  autor_id uuid default auth.uid() references auth.users (id) on delete set null,
  autor_nome text,
  tipo text not null default 'nota',
  texto text not null check (length(texto) between 1 and 4000)
);
alter table public.atividades drop constraint if exists atividades_tipo_check;
alter table public.atividades add constraint atividades_tipo_check
  check (tipo in ('nota', 'criado', 'etapa', 'proposta', 'contrato', 'dono', 'exibicao', 'renovacao'));
create index if not exists atividades_negocio on public.atividades (negocio_id, criado_em desc);

create table if not exists public.ajustes (
  chave text primary key,
  valor jsonb not null,
  atualizado_em timestamptz not null default now(),
  atualizado_por uuid references auth.users (id) on delete set null
);
insert into public.ajustes (chave, valor) values
  ('assinatura', '{"id": "autentique", "nome": "Autentique", "url": "https://painel.autentique.com.br/"}')
on conflict (chave) do nothing;
insert into public.ajustes (chave, valor) values
  ('etapas', '{"lista": [
    {"k": "lead", "t": "Lead", "c": "Lead", "p": 10},
    {"k": "contato", "t": "Contato feito", "c": "Contato", "p": 20},
    {"k": "proposta", "t": "Proposta enviada", "c": "Proposta", "p": 40, "papel": "proposta"},
    {"k": "negociacao", "t": "Negociação", "c": "Negociação", "p": 60, "papel": "negociacao"},
    {"k": "contrato", "t": "Contrato para assinar", "c": "Contrato", "p": 90, "papel": "contrato"}]}')
on conflict (chave) do nothing;

-- ---------- datas automáticas ----------
create or replace function public.negocio_datas() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.atualizado_em := now();
  if tg_op = 'UPDATE' then
    new.criado_em := old.criado_em;
    if new.etapa is distinct from old.etapa then new.etapa_em := now(); end if;
    if new.contrato_status is distinct from old.contrato_status then new.contrato_em := now(); end if;
  elsif new.contrato_status is not null then
    new.contrato_em := coalesce(new.contrato_em, now());
  end if;
  return new;
end;
$$;
drop trigger if exists antes_de_salvar_negocio on public.negocios;
create trigger antes_de_salvar_negocio before insert or update on public.negocios
  for each row execute function public.negocio_datas();

-- ---------- linha do tempo: cada mudança importante vira uma linha ----------
create or replace function public.nome_etapa(e text) returns text
language sql stable set search_path = '' as $$
  select coalesce(
    (select x ->> 't' from public.ajustes a, jsonb_array_elements(a.valor -> 'lista') x
     where a.chave = 'etapas' and x ->> 'k' = e limit 1),
    case e when 'lead' then 'Lead' when 'contato' then 'Contato feito' when 'proposta' then 'Proposta enviada'
      when 'negociacao' then 'Negociação' when 'contrato' then 'Contrato para assinar' when 'ganho' then 'Ganho'
      when 'perdido' then 'Perdido' else coalesce(e, '') end);
$$;

create or replace function public.negocio_historico() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  quem uuid := (select auth.uid());
  nome text := (select e.nome from public.equipe e where e.user_id = (select auth.uid()));
  pl text;
begin
  if tg_op = 'INSERT' then
    insert into public.atividades (negocio_id, autor_id, autor_nome, tipo, texto)
    values (new.id, quem, nome, 'criado', case when new.renovacao_de is not null then 'Renovação criada em ' else 'Negócio criado em ' end
      || public.nome_etapa(new.etapa) || '.');
    return null;
  end if;
  if new.etapa is distinct from old.etapa then
    pl := case new.plano when 'alta' then 'Alta Temporada' when 'temporada' then 'Semestral' when 'anual' then 'Anual' end;
    insert into public.atividades (negocio_id, autor_id, autor_nome, tipo, texto)
    values (new.id, quem, nome, 'etapa', public.nome_etapa(old.etapa) || ' → ' || public.nome_etapa(new.etapa)
      || case when new.etapa = 'ganho' and pl is not null then '. Plano ' || pl else '' end
      || case when new.etapa = 'perdido' and new.motivo_perda is not null then '. Motivo: ' || new.motivo_perda else '' end || '.');
  end if;
  if new.proposta_id is not null and new.proposta_id is distinct from old.proposta_id then
    insert into public.atividades (negocio_id, autor_id, autor_nome, tipo, texto)
    values (new.id, quem, nome, 'proposta', 'Proposta ligada ao negócio.');
  end if;
  if new.contrato_status is distinct from old.contrato_status then
    insert into public.atividades (negocio_id, autor_id, autor_nome, tipo, texto)
    values (new.id, quem, nome, 'contrato', case new.contrato_status when 'enviado' then 'Contrato enviado para assinatura.'
      when 'assinado' then 'Contrato assinado.' when 'recusado' then 'Contrato recusado.' else 'Contrato marcado como não enviado.' end);
  end if;
  if new.exibicao_url is distinct from old.exibicao_url then
    insert into public.atividades (negocio_id, autor_id, autor_nome, tipo, texto)
    values (new.id, quem, nome, 'exibicao', case when new.exibicao_url is null then 'Comprovante de exibição retirado.' else 'Comprovante de exibição anexado.' end);
  end if;
  if new.dono_id is distinct from old.dono_id then
    insert into public.atividades (negocio_id, autor_id, autor_nome, tipo, texto)
    values (new.id, quem, nome, 'dono', 'Negócio passado para ' || coalesce(new.dono_nome, 'outra pessoa') || '.');
  end if;
  return null;
end;
$$;
drop trigger if exists ao_salvar_negocio on public.negocios;
create trigger ao_salvar_negocio after insert or update on public.negocios
  for each row execute function public.negocio_historico();

-- ---------- acesso: vendedor vê e muda os seus; gerente vê todos; admin vê e muda todos ----------
alter table public.negocios enable row level security;
alter table public.atividades enable row level security;
alter table public.ajustes enable row level security;

revoke all on public.negocios, public.atividades, public.ajustes from anon;
grant select, insert, update, delete on public.negocios to authenticated;
grant select, insert, delete on public.atividades to authenticated;
grant select, insert, update on public.ajustes to authenticated;

drop policy if exists "negocios: ver os seus, gerente ou admin" on public.negocios;
create policy "negocios: ver os seus, gerente ou admin" on public.negocios for select to authenticated
  using (dono_id = (select auth.uid()) or (select public.ve_tudo()));
drop policy if exists "negocios: membro cria os seus" on public.negocios;
create policy "negocios: membro cria os seus" on public.negocios for insert to authenticated
  with check ((select public.sou_membro()) and (dono_id = (select auth.uid()) or (select public.sou_admin())));
drop policy if exists "negocios: dono ou admin altera" on public.negocios;
create policy "negocios: dono ou admin altera" on public.negocios for update to authenticated
  using (dono_id = (select auth.uid()) or (select public.sou_admin()))
  with check (dono_id = (select auth.uid()) or (select public.sou_admin()));
drop policy if exists "negocios: dono ou admin apaga" on public.negocios;
create policy "negocios: dono ou admin apaga" on public.negocios for delete to authenticated
  using (dono_id = (select auth.uid()) or (select public.sou_admin()));

drop policy if exists "atividades: quem vê o negócio" on public.atividades;
create policy "atividades: quem vê o negócio" on public.atividades for select to authenticated
  using (exists (select 1 from public.negocios n where n.id = negocio_id));
drop policy if exists "atividades: membro escreve notas" on public.atividades;
create policy "atividades: membro escreve notas" on public.atividades for insert to authenticated
  with check (autor_id = (select auth.uid()) and tipo = 'nota' and (select public.sou_membro())
    and exists (select 1 from public.negocios n where n.id = negocio_id));
drop policy if exists "atividades: autor ou admin apaga" on public.atividades;
create policy "atividades: autor ou admin apaga" on public.atividades for delete to authenticated
  using (autor_id = (select auth.uid()) or (select public.sou_admin()));

drop policy if exists "ajustes: equipe lê" on public.ajustes;
create policy "ajustes: equipe lê" on public.ajustes for select to authenticated
  using ((select public.sou_membro()));
drop policy if exists "ajustes: admin altera" on public.ajustes;
create policy "ajustes: admin altera" on public.ajustes for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

revoke execute on function public.negocio_datas(), public.negocio_historico(), public.nome_etapa(text) from public, anon, authenticated;

-- ---------- ocupação: conta também os negócios ganhos que não têm proposta fechada ----------
create or replace function public.ocupacao()
returns table (circuito text, marca text, plano text, fechada_em timestamptz)
language sql stable security definer set search_path = '' as $$
  select x.circuito, x.marca, x.plano, x.fechada_em from (
    select p.circuito, p.marca, p.plano, coalesce(p.status_em, p.criado_em) as fechada_em
    from public.propostas p
    where p.status = 'fechada'
    union all
    select n.circuito, n.marca, n.plano, n.etapa_em
    from public.negocios n
    where n.etapa = 'ganho' and n.plano is not null and n.circuito is not null
      and not exists (select 1 from public.propostas p where p.id = n.proposta_id and p.status = 'fechada')
  ) x
  where (select public.sou_membro())
  order by x.fechada_em;
$$;
revoke execute on function public.ocupacao() from public, anon;
grant execute on function public.ocupacao() to authenticated;

-- ---------- renovação: 30 dias antes do fim do plano de um negócio ganho, entra um negócio de renovação ----------
-- O site chama esta função ao abrir o CRM. Ela só cria o que falta, uma renovação por negócio ganho, e vale também
-- para planos vencidos há até 30 dias (para não perder nada na primeira vez).
create or replace function public.gerar_renovacoes() returns integer
language plpgsql security definer set search_path = '' as $$
declare
  r record; novo bigint; primeira text; criados integer := 0;
begin
  if not (select public.sou_membro()) then return 0; end if;
  primeira := coalesce((select a.valor -> 'lista' -> 0 ->> 'k' from public.ajustes a where a.chave = 'etapas'), 'lead');
  for r in
    select n.*, (n.etapa_em + make_interval(months => case n.plano when 'alta' then 4 when 'temporada' then 6 else 12 end))::date as vence
    from public.negocios n
    where n.etapa = 'ganho' and n.plano is not null
      and not exists (select 1 from public.negocios x where x.renovacao_de = n.id)
  loop
    continue when r.vence - 30 > current_date or r.vence < current_date - 30;
    novo := null;
    insert into public.negocios (dono_id, dono_nome, marca, contato, telefone, email, documento, segmento, origem, circuito,
      etapa, valor, plano, renovacao_de, proximo_passo, proximo_em)
    values (r.dono_id, r.dono_nome, r.marca, r.contato, r.telefone, r.email, r.documento, r.segmento, 'Renovação', r.circuito,
      primeira, r.valor, r.plano, r.id, 'Conversar sobre a renovação: o plano vence em ' || to_char(r.vence, 'DD/MM/YYYY'),
      greatest(current_date, r.vence - 30))
    on conflict do nothing
    returning id into novo;
    if novo is not null then
      criados := criados + 1;
      insert into public.atividades (negocio_id, tipo, texto)
      values (r.id, 'renovacao', 'Renovação criada no quadro: o plano vence em ' || to_char(r.vence, 'DD/MM/YYYY') || '.');
    end if;
  end loop;
  return criados;
end;
$$;
revoke execute on function public.gerar_renovacoes() from public, anon;
grant execute on function public.gerar_renovacoes() to authenticated;

-- ---------- propostas que já estão no histórico viram negócios (a mais recente de cada marca e vendedor) ----------
insert into public.negocios (criado_em, etapa_em, dono_id, dono_nome, marca, segmento, circuito, etapa, valor, plano, proposta_id)
select p.criado_em, coalesce(p.status_em, p.criado_em), p.vendedor_id, p.vendedor_nome, left(btrim(p.marca), 120),
       nullif(btrim(p.dados #>> '{campos,segmento}'), ''), p.circuito,
       case p.status when 'fechada' then 'ganho' when 'perdida' then 'perdido' when 'negociacao' then 'negociacao' else 'proposta' end,
       p.valor, p.plano, p.id
from (
  select distinct on (lower(btrim(marca)), vendedor_id) *
  from public.propostas
  where btrim(marca) <> ''
  order by lower(btrim(marca)), vendedor_id, criado_em desc
) p
where not exists (select 1 from public.negocios n where n.proposta_id = p.id)
  and not exists (select 1 from public.negocios n where lower(btrim(n.marca)) = lower(btrim(p.marca)) and n.dono_id is not distinct from p.vendedor_id);
