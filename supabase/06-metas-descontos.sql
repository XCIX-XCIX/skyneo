-- SkyNEO · Área da equipe · parte 6 (rodar depois do 05-financeiro.sql)
-- Metas de venda por pessoa e aprovação de desconto nas propostas.
-- Pode rodar de novo sem perder nada. Este arquivo é público: não tem e-mails, preços nem chaves.

-- ---------- metas: quanto cada pessoa deve fechar por mês ----------
create table if not exists public.metas (
  user_id uuid primary key references auth.users (id) on delete cascade,
  valor numeric(12,2) not null check (valor >= 0),
  atualizado_em timestamptz not null default now(),
  atualizado_por uuid default auth.uid() references auth.users (id) on delete set null
);
alter table public.metas enable row level security;
revoke all on public.metas from anon;
grant select, insert, update, delete on public.metas to authenticated;
drop policy if exists "metas: a sua, gerente ou admin" on public.metas;
create policy "metas: a sua, gerente ou admin" on public.metas for select to authenticated
  using (user_id = (select auth.uid()) or (select public.ve_tudo()));
drop policy if exists "metas: admin muda" on public.metas;
create policy "metas: admin muda" on public.metas for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

-- ---------- aprovação de desconto: acima do limite, o PDF da proposta só sai com o ok do admin ----------
-- O limite fica em ajustes ('descontos'), em % abaixo do pacote padrão do circuito. O admin muda pela aba Equipe.
insert into public.ajustes (chave, valor) values ('descontos', '{"limite": 10}') on conflict (chave) do nothing;

create table if not exists public.aprovacoes (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  vendedor_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  vendedor_nome text,
  marca text not null check (length(btrim(marca)) between 1 and 120),
  circuito text check (circuito in ('h', 'r', 'c')),
  desconto numeric(5,2) not null check (desconto between 0 and 100),
  assinatura text not null check (length(assinatura) <= 2000),
  dados jsonb not null default '{}',
  pedido text check (pedido is null or length(pedido) <= 500),
  status text not null default 'pendente' check (status in ('pendente', 'aprovado', 'recusado')),
  motivo text check (motivo is null or length(motivo) <= 300),
  decidido_em timestamptz,
  decidido_por uuid references auth.users (id) on delete set null,
  decidido_nome text
);
create index if not exists aprovacoes_status on public.aprovacoes (status, criado_em desc);
create index if not exists aprovacoes_vendedor on public.aprovacoes (vendedor_id, criado_em desc);

-- Quem pede não decide: o pedido sempre nasce pendente, e só o admin muda a situação (o banco anota quem e quando).
create or replace function public.aprovacao_regras() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    new.vendedor_id := (select auth.uid());
    new.vendedor_nome := coalesce((select e.nome from public.equipe e where e.user_id = new.vendedor_id), new.vendedor_nome);
    new.criado_em := now(); new.status := 'pendente'; new.motivo := null;
    new.decidido_em := null; new.decidido_por := null; new.decidido_nome := null;
    return new;
  end if;
  if not (select public.sou_admin()) then raise exception 'só um admin decide o desconto' using errcode = '42501'; end if;
  new.id := old.id; new.criado_em := old.criado_em; new.vendedor_id := old.vendedor_id; new.vendedor_nome := old.vendedor_nome;
  new.marca := old.marca; new.circuito := old.circuito; new.desconto := old.desconto; new.assinatura := old.assinatura;
  new.dados := old.dados; new.pedido := old.pedido;
  if new.status is distinct from old.status then
    new.decidido_em := case when new.status = 'pendente' then null else now() end;
    new.decidido_por := case when new.status = 'pendente' then null else (select auth.uid()) end;
    new.decidido_nome := case when new.status = 'pendente' then null else (select e.nome from public.equipe e where e.user_id = (select auth.uid())) end;
  else
    new.decidido_em := old.decidido_em; new.decidido_por := old.decidido_por; new.decidido_nome := old.decidido_nome;
  end if;
  if new.status <> 'recusado' then new.motivo := null; end if;
  return new;
end;
$$;
drop trigger if exists regras_da_aprovacao on public.aprovacoes;
create trigger regras_da_aprovacao before insert or update on public.aprovacoes
  for each row execute function public.aprovacao_regras();
revoke execute on function public.aprovacao_regras() from public, anon, authenticated;

alter table public.aprovacoes enable row level security;
revoke all on public.aprovacoes from anon;
grant select, insert, update, delete on public.aprovacoes to authenticated;
drop policy if exists "aprovacoes: os seus, gerente ou admin" on public.aprovacoes;
create policy "aprovacoes: os seus, gerente ou admin" on public.aprovacoes for select to authenticated
  using (vendedor_id = (select auth.uid()) or (select public.ve_tudo()));
drop policy if exists "aprovacoes: membro pede" on public.aprovacoes;
create policy "aprovacoes: membro pede" on public.aprovacoes for insert to authenticated
  with check ((select public.sou_membro()));
drop policy if exists "aprovacoes: admin decide" on public.aprovacoes;
create policy "aprovacoes: admin decide" on public.aprovacoes for update to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));
drop policy if exists "aprovacoes: quem pediu ou admin apaga" on public.aprovacoes;
create policy "aprovacoes: quem pediu ou admin apaga" on public.aprovacoes for delete to authenticated
  using ((vendedor_id = (select auth.uid()) and status = 'pendente') or (select public.sou_admin()));
