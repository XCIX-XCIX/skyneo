-- SkyNEO · Área da equipe · parte 3 (rodar depois do 02-acessos.sql)
-- Situação das propostas (funil), plano e valor fechados, e a ocupação dos circuitos para o painel.

alter table public.propostas
  add column if not exists status text not null default 'enviada' check (status in ('enviada', 'negociacao', 'fechada', 'perdida')),
  add column if not exists plano text check (plano in ('alta', 'temporada', 'anual')),
  add column if not exists valor numeric(12,2),
  add column if not exists status_em timestamptz;
create index if not exists propostas_status on public.propostas (status);

revoke update on public.propostas from authenticated;
grant update (status, plano, valor, status_em) on public.propostas to authenticated;
drop policy if exists "propostas: dono ou admin muda a situação" on public.propostas;
create policy "propostas: dono ou admin muda a situação" on public.propostas for update to authenticated
  using (vendedor_id = (select auth.uid()) or (select public.sou_admin()))
  with check (vendedor_id = (select auth.uid()) or (select public.sou_admin()));

create or replace function public.ocupacao()
returns table (circuito text, marca text, plano text, fechada_em timestamptz)
language sql stable security definer set search_path = '' as $$
  select p.circuito, p.marca, p.plano, coalesce(p.status_em, p.criado_em)
  from public.propostas p
  where p.status = 'fechada' and (select public.sou_membro())
  order by coalesce(p.status_em, p.criado_em);
$$;
revoke execute on function public.ocupacao() from public, anon;
grant execute on function public.ocupacao() to authenticated;

-- 15/12/2026: Ricardo com o mesmo acesso da CEO
update public.acessos set papel = 'admin' where email = 'ricardosimasrichter@gmail.com';
