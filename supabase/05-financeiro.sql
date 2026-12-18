-- SkyNEO · Área da equipe · parte 5 (rodar depois do 04-crm.sql)
-- Financeiro: contas a receber e a pagar, parcelas que nascem sozinhas quando um negócio é ganho, comissão
-- de quem vendeu, repasse aos locais, notas a emitir e comprovantes guardados no Storage.
-- Só admin vê e muda o financeiro; cada vendedor vê as próprias comissões.
-- Pode rodar de novo sem perder nada. Este arquivo é público: não tem e-mails, preços nem chaves.

-- ---------- cobrança combinada no negócio ganho ----------
alter table public.negocios
  add column if not exists cobranca_inicio date,
  add column if not exists cobranca_parcelas int;
alter table public.negocios drop constraint if exists negocios_cobranca_parcelas_check;
alter table public.negocios add constraint negocios_cobranca_parcelas_check check (cobranca_parcelas is null or cobranca_parcelas between 1 and 36);

-- ---------- lançamentos ----------
create table if not exists public.lancamentos (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  criado_por uuid default auth.uid() references auth.users (id) on delete set null,
  tipo text not null check (tipo in ('receber', 'pagar')),
  categoria text not null check (length(btrim(categoria)) between 1 and 60),
  descricao text not null check (length(btrim(descricao)) between 1 and 200),
  pessoa text,
  valor numeric(12,2) not null check (valor >= 0),
  vencimento date not null,
  pago_em date,
  negocio_id bigint references public.negocios (id) on delete set null,
  origem_id bigint references public.lancamentos (id) on delete cascade,
  parcela int,
  parcelas int,
  auto boolean not null default false,
  vendedor_id uuid references auth.users (id) on delete set null,
  cliente_pagou_em date,
  nf_status text check (nf_status in ('a_emitir', 'emitida', 'nao_precisa')),
  nf_numero text,
  nf_em date,
  comprovante text,
  obs text
);
create index if not exists lancamentos_vencimento on public.lancamentos (vencimento);
create index if not exists lancamentos_negocio on public.lancamentos (negocio_id);
create index if not exists lancamentos_origem on public.lancamentos (origem_id);
create index if not exists lancamentos_vendedor on public.lancamentos (vendedor_id);

-- ajustes do financeiro (regime, como emite nota, alíquota que o contador informar, comissão, repasse, contador)
insert into public.ajustes (chave, valor) values ('financeiro', '{}') on conflict (chave) do nothing;

-- ---------- parcelas automáticas ----------
-- Quando um negócio vira ganho (ou muda valor, plano, dono ou cobrança), as parcelas ainda não pagas são
-- refeitas: valor que falta dividido pelas parcelas que faltam, um vencimento por mês, mais a comissão de
-- quem vendeu e o repasse aos locais, se o admin definir esses percentuais. Saiu de ganho: as parcelas não
-- pagas saem junto (com a comissão e o repasse delas).
create or replace function public.gerar_cobranca(nid bigint) returns void
language plpgsql security definer set search_path = '' as $$
declare
  n_ public.negocios%rowtype;
  cfg jsonb := coalesce((select valor from public.ajustes where chave = 'financeiro'), '{}');
  pct_com numeric := nullif(cfg ->> 'comissao', '')::numeric;
  pct_rep numeric := nullif(cfg ->> 'repasse', '')::numeric;
  total int; pagas int; ja numeric; falta numeric; parc numeric; v numeric; i int; venc date; rid bigint; ini date;
  circ text;
begin
  select * into n_ from public.negocios where id = nid;
  if not found then return; end if;
  delete from public.lancamentos where negocio_id = nid and auto and tipo = 'receber' and pago_em is null;
  if n_.etapa <> 'ganho' or n_.valor is null or n_.valor <= 0 then return; end if;
  total := coalesce(n_.cobranca_parcelas, case n_.plano when 'anual' then 12 when 'temporada' then 6 else 4 end);
  ini := coalesce(n_.cobranca_inicio, (date_trunc('month', now()) + interval '1 month' + interval '9 days')::date);
  select count(*), coalesce(sum(valor), 0) into pagas, ja
    from public.lancamentos where negocio_id = nid and auto and tipo = 'receber';
  if pagas >= total then return; end if;
  falta := n_.valor - ja;
  if falta <= 0 then return; end if;
  parc := round(falta / (total - pagas), 2);
  circ := case n_.circuito when 'h' then 'Hotéis' when 'r' then 'Restaurantes' when 'c' then 'Jornada completa' else null end;
  for i in (pagas + 1)..total loop
    venc := (ini + make_interval(months => i - 1))::date;
    v := case when i = total then falta - parc * (total - pagas - 1) else parc end;
    insert into public.lancamentos (tipo, categoria, descricao, pessoa, valor, vencimento, negocio_id, parcela, parcelas, auto, nf_status, obs)
    values ('receber', 'Cota de anúncio', n_.marca || ' · parcela ' || i || ' de ' || total, n_.marca, v, venc, nid, i, total, true,
            case when cfg ->> 'nota' = 'nao_emite' then 'nao_precisa' else 'a_emitir' end, circ)
    returning id into rid;
    if pct_com > 0 and n_.dono_id is not null then
      insert into public.lancamentos (tipo, categoria, descricao, pessoa, valor, vencimento, negocio_id, origem_id, parcela, parcelas, auto, vendedor_id)
      values ('pagar', 'Comissão', 'Comissão · ' || n_.marca || ' · parcela ' || i || ' de ' || total, n_.dono_nome,
              round(v * pct_com / 100, 2), venc, nid, rid, i, total, true, n_.dono_id);
    end if;
    if pct_rep > 0 then
      insert into public.lancamentos (tipo, categoria, descricao, pessoa, valor, vencimento, negocio_id, origem_id, parcela, parcelas, auto)
      values ('pagar', 'Repasse aos locais', 'Repasse · ' || n_.marca || ' · parcela ' || i || ' de ' || total, 'Hotéis e restaurantes parceiros',
              round(v * pct_rep / 100, 2), venc, nid, rid, i, total, true);
    end if;
  end loop;
end;
$$;

create or replace function public.negocio_financeiro() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'DELETE' then
    delete from public.lancamentos where negocio_id = old.id and auto and tipo = 'receber' and pago_em is null;
    return old;
  end if;
  if new.etapa = 'ganho' or (tg_op = 'UPDATE' and old.etapa = 'ganho') then
    if tg_op = 'INSERT' or old.etapa is distinct from new.etapa or old.valor is distinct from new.valor
       or old.plano is distinct from new.plano or old.dono_id is distinct from new.dono_id
       or old.cobranca_inicio is distinct from new.cobranca_inicio or old.cobranca_parcelas is distinct from new.cobranca_parcelas then
      perform public.gerar_cobranca(new.id);
    end if;
  end if;
  return null;
end;
$$;
drop trigger if exists ao_ganhar_negocio on public.negocios;
create trigger ao_ganhar_negocio after insert or update on public.negocios
  for each row execute function public.negocio_financeiro();
drop trigger if exists antes_de_apagar_negocio on public.negocios;
create trigger antes_de_apagar_negocio before delete on public.negocios
  for each row execute function public.negocio_financeiro();

-- quando o cliente paga uma parcela, a comissão e o repasse dela ficam liberados
create or replace function public.lancamento_pago() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.tipo = 'receber' and new.pago_em is distinct from old.pago_em then
    update public.lancamentos set cliente_pagou_em = new.pago_em where origem_id = new.id;
  end if;
  return null;
end;
$$;
drop trigger if exists ao_pagar_lancamento on public.lancamentos;
create trigger ao_pagar_lancamento after update on public.lancamentos
  for each row execute function public.lancamento_pago();

-- ---------- acesso ----------
alter table public.lancamentos enable row level security;
revoke all on public.lancamentos from anon;
grant select, insert, update, delete on public.lancamentos to authenticated;

drop policy if exists "lancamentos: admin, ou o vendedor vê a própria comissão" on public.lancamentos;
create policy "lancamentos: admin, ou o vendedor vê a própria comissão" on public.lancamentos for select to authenticated
  using ((select public.sou_admin()) or (categoria = 'Comissão' and vendedor_id = (select auth.uid())));
drop policy if exists "lancamentos: admin altera" on public.lancamentos;
create policy "lancamentos: admin altera" on public.lancamentos for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

-- os ajustes do financeiro só o admin lê
drop policy if exists "ajustes: equipe lê" on public.ajustes;
create policy "ajustes: equipe lê" on public.ajustes for select to authenticated
  using ((select public.sou_membro()) and (chave <> 'financeiro' or (select public.sou_admin())));

revoke execute on function public.gerar_cobranca(bigint), public.negocio_financeiro(), public.lancamento_pago() from public, anon, authenticated;

-- ---------- comprovantes e notas: pasta privada no Storage, só admin ----------
insert into storage.buckets (id, name, public) values ('financeiro', 'financeiro', false) on conflict (id) do nothing;
drop policy if exists "financeiro: admin lê" on storage.objects;
create policy "financeiro: admin lê" on storage.objects for select to authenticated
  using (bucket_id = 'financeiro' and (select public.sou_admin()));
drop policy if exists "financeiro: admin envia" on storage.objects;
create policy "financeiro: admin envia" on storage.objects for insert to authenticated
  with check (bucket_id = 'financeiro' and (select public.sou_admin()));
drop policy if exists "financeiro: admin troca" on storage.objects;
create policy "financeiro: admin troca" on storage.objects for update to authenticated
  using (bucket_id = 'financeiro' and (select public.sou_admin()));
drop policy if exists "financeiro: admin apaga" on storage.objects;
create policy "financeiro: admin apaga" on storage.objects for delete to authenticated
  using (bucket_id = 'financeiro' and (select public.sou_admin()));
