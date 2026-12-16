-- SkyNEO · Área da equipe · parte 2 (rodar depois do schema.sql)
-- Lista de e-mails liberados, papel de gerente, bloqueio de contas não liberadas e "liberar nova senha".

alter table public.equipe drop constraint if exists equipe_papel_check;
alter table public.equipe add constraint equipe_papel_check check (papel in ('admin', 'gerente', 'vendedor'));

create table if not exists public.acessos (
  email text primary key check (email = lower(btrim(email)) and email like '%@%'),
  nome text not null,
  papel text not null default 'vendedor' check (papel in ('admin', 'gerente', 'vendedor')),
  criado_em timestamptz not null default now()
);
alter table public.acessos enable row level security;
revoke all on public.acessos from anon;
grant select, insert, update, delete on public.acessos to authenticated;

create or replace function public.ve_tudo() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.equipe where user_id = (select auth.uid()) and papel in ('admin', 'gerente'));
$$;

drop policy if exists "acessos: admin" on public.acessos;
create policy "acessos: admin" on public.acessos for all to authenticated
  using ((select public.sou_admin())) with check ((select public.sou_admin()));

drop policy if exists "propostas: ver as suas ou admin" on public.propostas;
drop policy if exists "propostas: ver as suas, gerente ou admin" on public.propostas;
create policy "propostas: ver as suas, gerente ou admin" on public.propostas for select to authenticated
  using (vendedor_id = (select auth.uid()) or (select public.ve_tudo()));

create or replace function public.so_liberados() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.acessos where email = lower(btrim(new.email))) then
    raise exception 'acesso_nao_liberado' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
drop trigger if exists antes_de_criar_usuario on auth.users;
create trigger antes_de_criar_usuario before insert on auth.users
  for each row execute function public.so_liberados();

create or replace function public.novo_membro() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.equipe (user_id, nome, email, papel)
  select new.id, a.nome, lower(new.email), a.papel
  from public.acessos a where a.email = lower(btrim(new.email))
  on conflict (user_id) do update set nome = excluded.nome, papel = excluded.papel, email = excluded.email;
  return new;
end;
$$;

create or replace function public.sincronizar_acesso() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op in ('UPDATE', 'DELETE') then
    delete from public.equipe where lower(email) = old.email
      and (tg_op = 'DELETE' or old.email <> new.email);
  end if;
  if tg_op in ('INSERT', 'UPDATE') then
    insert into public.equipe (user_id, nome, email, papel)
    select u.id, new.nome, new.email, new.papel from auth.users u where lower(u.email) = new.email
    on conflict (user_id) do update set nome = excluded.nome, papel = excluded.papel, email = excluded.email;
  end if;
  return null;
end;
$$;
drop trigger if exists ao_mudar_acesso on public.acessos;
create trigger ao_mudar_acesso after insert or update or delete on public.acessos
  for each row execute function public.sincronizar_acesso();

create or replace function public.reiniciar_senha(alvo text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.sou_admin() then raise exception 'sem_permissao' using errcode = '42501'; end if;
  if (select auth.uid()) in (select id from auth.users where lower(email) = lower(btrim(alvo))) then
    raise exception 'nao_pode_a_si_mesmo' using errcode = 'P0001';
  end if;
  delete from auth.users where lower(email) = lower(btrim(alvo));
end;
$$;

revoke execute on function public.so_liberados(), public.novo_membro(), public.sincronizar_acesso() from public, anon, authenticated;
revoke execute on function public.sou_membro(), public.sou_admin(), public.ve_tudo(), public.reiniciar_senha(text) from public, anon;
grant execute on function public.sou_membro(), public.sou_admin(), public.ve_tudo(), public.reiniciar_senha(text) to authenticated;

-- Primeiro acesso: troque pelo e-mail e nome reais de quem será admin antes de rodar.
-- Este arquivo é público: não deixe e-mails reais nele. Os outros acessos são liberados pelo site (aba Equipe).
insert into public.acessos (email, nome, papel) values
  ('ceo@exemplo.com', 'Nome da CEO', 'admin')
on conflict (email) do update set nome = excluded.nome, papel = excluded.papel;
