-- SkyNEO · Área da equipe · parte 7 (rodar depois do 06-metas-descontos.sql)
-- Ficha de cada local do circuito (hotel ou restaurante): endereço, telas, público, contato e até 4 fotos.
-- A equipe lê; só o admin muda. As fotos ficam no bucket público "locais" (fotos de lobby e salão, que vão nas propostas).
-- Pode rodar de novo sem perder nada. Este arquivo é público: não tem e-mails, preços nem chaves.

create table if not exists public.locais (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  circuito text not null check (circuito in ('h', 'r')),
  nome text not null check (length(btrim(nome)) between 1 and 80),
  endereco text check (endereco is null or length(endereco) <= 200),
  bairro text check (bairro is null or length(bairro) <= 80),
  telas integer check (telas is null or telas between 0 and 200),
  telas_desc text check (telas_desc is null or length(telas_desc) <= 120),
  quartos integer check (quartos is null or quartos between 0 and 5000),
  publico text check (publico is null or length(publico) <= 300),
  fotos text[] not null default '{}' check (cardinality(fotos) <= 4),
  contato_nome text check (contato_nome is null or length(contato_nome) <= 80),
  contato_tel text check (contato_tel is null or length(contato_tel) <= 30),
  ativo boolean not null default true,
  ordem integer not null default 0,
  obs text check (obs is null or length(obs) <= 1000)
);
create index if not exists locais_circuito on public.locais (circuito, ordem);

create or replace function public.local_datas() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.atualizado_em := now();
  if tg_op = 'UPDATE' then new.criado_em := old.criado_em; end if;
  return new;
end;
$$;
drop trigger if exists antes_de_salvar_local on public.locais;
create trigger antes_de_salvar_local before insert or update on public.locais
  for each row execute function public.local_datas();
revoke execute on function public.local_datas() from public, anon, authenticated;

alter table public.locais enable row level security;
revoke all on public.locais from anon;
grant select, insert, update, delete on public.locais to authenticated;
drop policy if exists "locais: equipe lê" on public.locais;
create policy "locais: equipe lê" on public.locais for select to authenticated
  using ((select public.sou_membro()));
drop policy if exists "locais: admin muda" on public.locais;
create policy "locais: admin muda" on public.locais for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

-- ---------- fotos: bucket público, só o admin envia ou apaga ----------
insert into storage.buckets (id, name, public) values ('locais', 'locais', true)
on conflict (id) do update set public = true;
drop policy if exists "locais: admin envia fotos" on storage.objects;
create policy "locais: admin envia fotos" on storage.objects for insert to authenticated
  with check (bucket_id = 'locais' and (select public.sou_admin()));
drop policy if exists "locais: admin troca fotos" on storage.objects;
create policy "locais: admin troca fotos" on storage.objects for update to authenticated
  using (bucket_id = 'locais' and (select public.sou_admin())) with check (bucket_id = 'locais' and (select public.sou_admin()));
drop policy if exists "locais: admin apaga fotos" on storage.objects;
create policy "locais: admin apaga fotos" on storage.objects for delete to authenticated
  using (bucket_id = 'locais' and (select public.sou_admin()));
drop policy if exists "locais: equipe lista fotos" on storage.objects;
create policy "locais: equipe lista fotos" on storage.objects for select to authenticated
  using (bucket_id = 'locais' and (select public.sou_membro()));

-- ---------- primeira vez: a lista de cada circuito (Hotéis e Restaurantes) vira uma ficha por local ----------
-- Cada linha "Nome | detalhe" do pacote do circuito vira um local. Só roda para o circuito que ainda não tem fichas.
insert into public.locais (circuito, nome, telas, telas_desc, ordem)
select c.id,
       left(btrim(split_part(l.linha, '|', 1)), 80),
       case when c.id = 'h' then 1 else nullif(substring(l.linha from '\|\s*(\d+)'), '')::integer end,
       case when c.id = 'h' then 'Totem LED vertical de 1,90 m na recepção'
            else left(nullif(btrim(substr(l.linha, length(split_part(l.linha, '|', 1)) + 2)), ''), 120) end,
       l.n
from public.circuitos c
cross join lateral unnest(string_to_array(coalesce(c.dados ->> 'hoteis', ''), E'\n')) with ordinality as l(linha, n)
where c.id in ('h', 'r') and btrim(split_part(l.linha, '|', 1)) <> ''
  and not exists (select 1 from public.locais x where x.circuito = c.id);
