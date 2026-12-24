-- Viajes compartidos. El contenido llega ya cifrado desde el navegador:
-- aquí solo hay identificadores, huellas (SHA-256) y contadores.
create table public.viajes_codigos (huella text primary key, usado timestamptz);
create table public.viajes_duenos (id bigint generated always as identity primary key, huella text not null unique, creado timestamptz not null default now());
create table public.viajes_compartidos (
  id text primary key check (id ~ '^[A-Za-z0-9_-]{22}$'),
  dueno bigint not null references public.viajes_duenos(id) on delete cascade,
  huella text not null, listo boolean not null default false,
  fotos int not null check (fotos between 0 and 600), bytes bigint not null check (bytes between 0 and 262144000),
  creado timestamptz not null default now(), caduca timestamptz,
  fallos int not null default 0, espera timestamptz, abierto int not null default 0, ultima timestamptz);
create index on public.viajes_compartidos (dueno);
alter table public.viajes_codigos enable row level security;
alter table public.viajes_duenos enable row level security;
alter table public.viajes_compartidos enable row level security;
revoke all on public.viajes_codigos, public.viajes_duenos, public.viajes_compartidos from anon, authenticated;

-- código de activación de un solo uso -> llave del dispositivo del dueño
create function public.viajes_activar(p_codigo text, p_llave text) returns boolean language plpgsql security invoker set search_path = '' as $$
begin
  update public.viajes_codigos set usado = now() where huella = p_codigo and usado is null;
  if not found then return false; end if;
  insert into public.viajes_duenos (huella) values (p_llave); return true;
end $$;
create function public.viajes_dueno(p_llave text) returns bigint language sql stable security invoker set search_path = '' as $$
  select id from public.viajes_duenos where huella = p_llave $$;
create function public.viajes_crear(p_dueno bigint, p_id text, p_huella text, p_dias int, p_fotos int, p_bytes bigint) returns text language plpgsql security invoker set search_path = '' as $$
begin
  perform pg_advisory_xact_lock(727401);
  if (select coalesce(sum(bytes), 0) from public.viajes_compartidos) + p_bytes > 900000000 then return 'espacio'; end if;
  insert into public.viajes_compartidos (id, dueno, huella, fotos, bytes, caduca)
  values (p_id, p_dueno, p_huella, p_fotos, p_bytes, case when p_dias > 0 then now() + make_interval(days => p_dias) end);
  return 'ok';
exception when unique_violation then return 'existe';
end $$;
create function public.viajes_listo(p_dueno bigint, p_id text) returns boolean language sql security invoker set search_path = '' as $$
  with u as (update public.viajes_compartidos set listo = true where id = p_id and dueno = p_dueno returning 1) select exists (select 1 from u) $$;
create function public.viajes_lista(p_dueno bigint) returns table (id text, listo boolean, fotos int, bytes bigint, creado timestamptz, caduca timestamptz, abierto int, ultima timestamptz, bloqueado boolean) language sql stable security invoker set search_path = '' as $$
  select v.id, v.listo, v.fotos, v.bytes, v.creado, v.caduca, v.abierto, v.ultima, v.fallos >= 25 from public.viajes_compartidos v where v.dueno = p_dueno order by v.creado desc $$;
create function public.viajes_ver(p_dueno bigint, p_id text) returns int language sql stable security invoker set search_path = '' as $$
  select fotos from public.viajes_compartidos where id = p_id and dueno = p_dueno $$;
create function public.viajes_desbloquear(p_dueno bigint, p_id text) returns boolean language sql security invoker set search_path = '' as $$
  with u as (update public.viajes_compartidos set fallos = 0, espera = null where id = p_id and dueno = p_dueno returning 1) select exists (select 1 from u) $$;
create function public.viajes_borrar(p_id text) returns void language sql security invoker set search_path = '' as $$
  delete from public.viajes_compartidos where id = p_id $$;
-- caducados, y subidas a medias de hace más de un día
create function public.viajes_caducados() returns table (id text, fotos int) language sql stable security invoker set search_path = '' as $$
  select v.id, v.fotos from public.viajes_compartidos v where v.caduca < now() or (not v.listo and v.creado < now() - interval '1 day') limit 5 $$;
-- un intento de PIN: cada 5 fallos hay que esperar, a los 25 se bloquea
create function public.viajes_intento(p_id text, p_huella text) returns table (estado text, quedan int, segundos int, fotos int, caduca timestamptz) language plpgsql security invoker set search_path = '' as $$
declare v public.viajes_compartidos;
begin
  select * into v from public.viajes_compartidos c where c.id = p_id for update;
  if not found or not v.listo or v.caduca < now() then return query select 'no'::text, 0, 0, 0, null::timestamptz; return; end if;
  if v.fallos >= 25 then return query select 'bloqueado'::text, 0, 0, 0, null::timestamptz; return; end if;
  if v.espera > now() then return query select 'espera'::text, 0, ceil(extract(epoch from v.espera - now()))::int, 0, null::timestamptz; return; end if;
  if v.huella = p_huella then
    update public.viajes_compartidos c set fallos = 0, espera = null, abierto = c.abierto + 1, ultima = now() where c.id = p_id;
    return query select 'ok'::text, 0, 0, v.fotos, v.caduca; return;
  end if;
  update public.viajes_compartidos c set fallos = c.fallos + 1, espera = case when (c.fallos + 1) % 5 = 0 then now() + interval '15 minutes' * ((c.fallos + 1) / 5) end where c.id = p_id;
  return query select 'pin'::text, 4 - v.fallos % 5, 0, 0, null::timestamptz;
end $$;
do $$ declare f record; begin
  for f in select p.oid::regprocedure as n from pg_proc p join pg_namespace s on s.oid = p.pronamespace where s.nspname = 'public' and p.proname like 'viajes\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated', f.n); execute format('grant execute on function %s to service_role', f.n);
  end loop; end $$;
grant select, insert, update, delete on public.viajes_codigos, public.viajes_duenos, public.viajes_compartidos to service_role;
