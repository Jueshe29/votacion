-- =====================================================================
--  Votación en vivo · Script de base de datos para Supabase
--  Cópialo completo en Supabase → SQL Editor → New query → Run.
--  Puedes ejecutarlo de nuevo sin problema: no duplica nada.
-- =====================================================================

-- 1) Tablas ------------------------------------------------------------

create table if not exists public.sessions (
  code        text primary key,
  host_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title       text not null,
  duration    integer not null default 0 check (duration between 0 and 600),
  questions   jsonb not null,
  current     integer not null default -1,
  state       text not null default 'lobby' check (state in ('lobby', 'question', 'results', 'ended')),
  started_at  timestamptz,
  created_at  timestamptz not null default now()
);
-- Cuántas veces se ha reiniciado la sesión (avisa a los celulares que deben volver a entrar)
alter table public.sessions add column if not exists resets integer not null default 0;

create table if not exists public.participants (
  session_code text not null references public.sessions (code) on delete cascade,
  user_id      uuid not null default auth.uid(),
  joined_at    timestamptz not null default now(),
  primary key (session_code, user_id)
);

create table if not exists public.votes (
  session_code text not null references public.sessions (code) on delete cascade,
  question     integer not null,
  user_id      uuid not null default auth.uid(),
  choice       integer not null check (choice between 0 and 5),
  created_at   timestamptz not null default now(),
  -- Un solo voto por persona y por pregunta
  primary key (session_code, question, user_id)
);

-- 2) La hora de inicio de cada pregunta la pone el servidor --------------

create or replace function public.set_started_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.state = 'question'
     and (old.state is distinct from 'question' or old.current is distinct from new.current) then
    new.started_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists sessions_set_started_at on public.sessions;
create trigger sessions_set_started_at
  before update on public.sessions
  for each row execute function public.set_started_at();

-- Hora del servidor (sincroniza el temporizador entre proyector y celulares)
create or replace function public.server_now()
returns timestamptz
language sql
stable
set search_path = ''
as $$ select now() $$;

-- 3) Seguridad (Row Level Security) ---------------------------------------

alter table public.sessions     enable row level security;
alter table public.participants enable row level security;
alter table public.votes        enable row level security;

-- Sesiones: todos pueden verlas; solo el presentador que la creó puede modificarla
drop policy if exists "sesiones_leer"      on public.sessions;
drop policy if exists "sesiones_crear"     on public.sessions;
drop policy if exists "sesiones_editar"    on public.sessions;
drop policy if exists "sesiones_eliminar"  on public.sessions;
create policy "sesiones_leer"     on public.sessions for select to authenticated using (true);
create policy "sesiones_crear"    on public.sessions for insert to authenticated with check (host_id = (select auth.uid()));
create policy "sesiones_editar"   on public.sessions for update to authenticated using (host_id = (select auth.uid())) with check (host_id = (select auth.uid()));
create policy "sesiones_eliminar" on public.sessions for delete to authenticated using (host_id = (select auth.uid()));

-- Participantes: cada persona solo se registra a sí misma
drop policy if exists "participantes_leer"   on public.participants;
drop policy if exists "participantes_unirse" on public.participants;
drop policy if exists "participantes_borrar" on public.participants;
create policy "participantes_leer"   on public.participants for select to authenticated using (true);
create policy "participantes_unirse" on public.participants for insert to authenticated with check (user_id = (select auth.uid()));
-- Botón "Reiniciar": solo el presentador de la sesión puede sacar a los participantes
create policy "participantes_borrar" on public.participants for delete to authenticated using (
  exists (
    select 1 from public.sessions s
    where s.code = session_code and s.host_id = (select auth.uid())
  )
);

-- Votos: cada persona vota por sí misma, solo en la pregunta abierta en ese momento
drop policy if exists "votos_leer"   on public.votes;
drop policy if exists "votos_votar"  on public.votes;
drop policy if exists "votos_borrar" on public.votes;
create policy "votos_leer"  on public.votes for select to authenticated using (true);
create policy "votos_votar" on public.votes for insert to authenticated with check (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.sessions s
    where s.code = session_code and s.state = 'question' and s.current = question
  )
);
-- Botón "Reiniciar": solo el presentador que creó la sesión puede borrar sus votos
create policy "votos_borrar" on public.votes for delete to authenticated using (
  exists (
    select 1 from public.sessions s
    where s.code = session_code and s.host_id = (select auth.uid())
  )
);

-- 4) Tiempo real ------------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array['sessions', 'participants', 'votes'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- 5) Opcional: limpieza ------------------------------------------------------
-- Para borrar sesiones de más de 30 días (con sus votos), ejecuta cuando quieras:
--   delete from public.sessions where created_at < now() - interval '30 days';
